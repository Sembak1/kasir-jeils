import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/transaction_record.dart';

class ExportService {
  ExportService._();

  static String _escapeCsv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static Future<String> buildCsvContent(
    List<TransactionRecord> transactions,
  ) async {
    final lines = <String>[
      [
        'No',
        'No. Nota',
        'Tanggal',
        'Waktu (WIB)',
        'Daftar Item',
        'Jumlah Item',
        'Catatan',
        'Metode Bayar',
        'Total (Rp)',
        'Bayar (Rp)',
        'Kembalian (Rp)',
      ].join(';'),
    ];

    var totalOmzet = 0;
    var totalQty = 0;
    for (var i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      totalOmzet += tx.total;
      totalQty += tx.totalItems;
      final detail = tx.items.map((e) => '${e.name} (${e.qty}x)').join(', ');
      final note = tx.note.isEmpty ? '-' : tx.note;
      lines.add([
        '${i + 1}',
        tx.txNumber,
        tx.date,
        tx.time,
        _escapeCsv(detail),
        '${tx.totalItems}',
        _escapeCsv(note),
        tx.method,
        '${tx.total}',
        '${tx.paid}',
        '${tx.changeAmount}',
      ].join(';'));
    }

    lines.add([
      '',
      'TOTAL',
      '',
      '',
      '',
      '$totalQty',
      '',
      '',
      '$totalOmzet',
      '',
      '',
    ].join(';'));

    // UTF-8 BOM ensures Excel opens Indonesian characters & columns cleanly
    return '\uFEFF${lines.join('\n')}';
  }

  static Future<File> exportDailyCsv({
    required List<TransactionRecord> transactions,
    required String selectedDate,
  }) async {
    final content = await buildCsvContent(transactions);
    final dir = await getTemporaryDirectory();
    final fileName = 'Kasir_Jeils_Laporan_$selectedDate.csv';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(utf8.encode(content), flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Laporan Kasir Jeil\'s $selectedDate',
      text: 'Backup laporan transaksi Kasir Jeil\'s tanggal $selectedDate.',
    );
    return file;
  }
}
