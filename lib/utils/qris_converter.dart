class QrisTag {
  final String id;
  final String value;

  QrisTag(this.id, this.value);
}

class QrisParseResult {
  final bool ok;
  final String error;
  final String payload;
  final List<QrisTag> tags;
  final String merchantName;
  final String merchantCity;
  final String pointOfInitiation;

  const QrisParseResult({
    required this.ok,
    this.error = '',
    this.payload = '',
    this.tags = const [],
    this.merchantName = '',
    this.merchantCity = '',
    this.pointOfInitiation = '11',
  });
}

class QrisDynamicResult {
  final bool ok;
  final String error;
  final String payload;
  final int amount;
  final String merchantName;
  final String merchantCity;

  const QrisDynamicResult({
    required this.ok,
    this.error = '',
    this.payload = '',
    this.amount = 0,
    this.merchantName = '',
    this.merchantCity = '',
  });
}

class QrisConverter {
  QrisConverter._();

  static String crc16CcittFalse(String input) {
    var crc = 0xFFFF;
    for (var i = 0; i < input.length; i++) {
      crc ^= (input.codeUnitAt(i) << 8);
      for (var j = 0; j < 8; j++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static List<QrisTag>? _parseTlv(String payload, void Function(String) onError) {
    final tags = <QrisTag>[];
    var index = 0;

    while (index < payload.length) {
      if (index + 4 > payload.length) {
        onError('Format QRIS terpotong atau tidak lengkap.');
        return null;
      }
      final id = payload.substring(index, index + 2);
      final lenStr = payload.substring(index + 2, index + 4);
      if (!RegExp(r'^\d{2}$').hasMatch(lenStr)) {
        onError('Panjang tag QRIS tidak valid pada tag $id.');
        return null;
      }
      final len = int.parse(lenStr);
      final valueStart = index + 4;
      final valueEnd = valueStart + len;
      if (valueEnd > payload.length) {
        onError('Isi tag $id melebihi panjang teks QRIS.');
        return null;
      }
      tags.add(QrisTag(id, payload.substring(valueStart, valueEnd)));
      index = valueEnd;
    }
    return tags;
  }

  static String _formatTlv(String id, String value) {
    final len = value.length.toString().padLeft(2, '0');
    return '$id$len$value';
  }

  static QrisParseResult validateAndParse(String rawPayload) {
    final cleaned = rawPayload.replaceAll(RegExp(r'\r?\n'), '').trim();
    if (cleaned.isEmpty) {
      return const QrisParseResult(ok: false, error: 'Teks QRIS masih kosong.');
    }
    if (!cleaned.startsWith('00')) {
      return const QrisParseResult(
        ok: false,
        error: 'Teks harus diawali format EMVCo/QRIS (00...).',
      );
    }

    String parseError = '';
    final tags = _parseTlv(cleaned, (e) => parseError = e);
    if (tags == null) {
      return QrisParseResult(ok: false, error: parseError);
    }

    final tagMap = <String, String>{};
    for (final t in tags) {
      tagMap[t.id] = t.value;
    }

    final crcTag = tagMap['63'];
    if (crcTag == null || crcTag.length != 4) {
      return const QrisParseResult(
        ok: false,
        error: 'Tag CRC (63) QRIS tidak ditemukan atau tidak lengkap.',
      );
    }

    final bodyWithoutCrc = cleaned.substring(0, cleaned.length - 4);
    final expectedCrc = crc16CcittFalse(bodyWithoutCrc);
    if (crcTag.toUpperCase() != expectedCrc) {
      return const QrisParseResult(
        ok: false,
        error: 'Checksum CRC QRIS tidak cocok. Pastikan seluruh teks tersalin tanpa terpotong.',
      );
    }

    if (tagMap['58'] != 'ID' && tagMap['53'] != '360') {
      return const QrisParseResult(
        ok: false,
        error: 'Kode QR ini bukan standar QRIS Indonesia (IDR/ID).',
      );
    }

    return QrisParseResult(
      ok: true,
      payload: cleaned,
      tags: tags,
      merchantName: tagMap['59'] ?? 'Merchant QRIS',
      merchantCity: tagMap['60'] ?? '',
      pointOfInitiation: tagMap['01'] ?? '11',
    );
  }

  static QrisDynamicResult toDynamic(String staticPayload, int amount) {
    final check = validateAndParse(staticPayload);
    if (!check.ok) {
      return QrisDynamicResult(ok: false, error: check.error);
    }
    if (amount <= 0) {
      return const QrisDynamicResult(
        ok: false,
        error: 'Nominal transaksi harus lebih dari Rp 0.',
      );
    }

    final outTags = check.tags
        .where((t) => t.id != '63' && t.id != '54')
        .map((t) => QrisTag(t.id, t.value))
        .toList();

    var hasTag01 = false;
    for (var i = 0; i < outTags.length; i++) {
      if (outTags[i].id == '01') {
        outTags[i] = QrisTag('01', '12');
        hasTag01 = true;
      }
    }
    if (!hasTag01) {
      outTags.insert(outTags.isNotEmpty ? 1 : 0, QrisTag('01', '12'));
    }

    var insertIdx = outTags.indexWhere((t) => t.id == '53');
    if (insertIdx != -1) {
      insertIdx += 1;
    } else {
      insertIdx = outTags.indexWhere((t) => t.id == '58');
      if (insertIdx == -1) insertIdx = outTags.length;
    }
    outTags.insert(insertIdx, QrisTag('54', amount.toString()));

    final buffer = StringBuffer();
    for (final t in outTags) {
      buffer.write(_formatTlv(t.id, t.value));
    }
    buffer.write('6304');
    final body = buffer.toString();
    final dynamicPayload = '$body${crc16CcittFalse(body)}';

    return QrisDynamicResult(
      ok: true,
      payload: dynamicPayload,
      amount: amount,
      merchantName: check.merchantName,
      merchantCity: check.merchantCity,
    );
  }
}
