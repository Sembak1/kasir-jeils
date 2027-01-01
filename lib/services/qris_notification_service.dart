import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

const bool kEnableNotifListener = bool.fromEnvironment(
  'ENABLE_NOTIF_LISTENER',
  defaultValue: true,
);

class IncomingPaymentNotification {
  final String id;
  final String packageName;
  final String title;
  final String text;
  final int timestampMs;
  final int? parsedAmount;
  final bool isLikelyIncoming;
  final bool isSimulated;

  const IncomingPaymentNotification({
    required this.id,
    required this.packageName,
    required this.title,
    required this.text,
    required this.timestampMs,
    this.parsedAmount,
    this.isLikelyIncoming = false,
    this.isSimulated = false,
  });

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  String get formattedTime {
    final wib = timestamp.toUtc().add(const Duration(hours: 7));
    final h = wib.hour.toString().padLeft(2, '0');
    final m = wib.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  factory IncomingPaymentNotification.fromMap(Map<dynamic, dynamic> map) {
    final title = (map['title'] as String?) ?? '';
    final text = (map['text'] as String?) ?? '';
    final combined = '$title $text';
    final amount = QrisNotificationService.parseRupiahAmount(combined);
    final incoming = QrisNotificationService.isLikelyIncomingPayment(combined);

    return IncomingPaymentNotification(
      id: (map['id'] as String?) ?? '${DateTime.now().microsecondsSinceEpoch}',
      packageName: (map['packageName'] as String?) ?? '',
      title: title,
      text: text,
      timestampMs: (map['timestamp'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      parsedAmount: amount,
      isLikelyIncoming: incoming,
    );
  }
}

class QrisNotificationService {
  QrisNotificationService._();
  static final QrisNotificationService instance = QrisNotificationService._();

  static const _methodChannel = MethodChannel('com.kasirjeils.app/qris_notifications');
  static const _eventChannel = EventChannel('com.kasirjeils.app/qris_notifications_stream');

  final StreamController<IncomingPaymentNotification> _controller =
      StreamController<IncomingPaymentNotification>.broadcast();
  StreamSubscription<dynamic>? _nativeSub;
  final List<IncomingPaymentNotification> _recent = [];

  Stream<IncomingPaymentNotification> get stream => _controller.stream;
  List<IncomingPaymentNotification> get recentNotifications => List.unmodifiable(_recent);

  void startListening() {
    if (!Platform.isAndroid || _nativeSub != null) return;
    _nativeSub = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          final parsed = IncomingPaymentNotification.fromMap(event);
          _record(parsed);
          _controller.add(parsed);
        }
      },
      onError: (_) {
        // Ignore platform stream errors cleanly so POS keeps working offline
      },
    );
  }

  void _record(IncomingPaymentNotification item) {
    if (_recent.any((e) => e.id == item.id)) return;
    _recent.insert(0, item);
    if (_recent.length > 20) {
      _recent.removeLast();
    }
  }

  Future<bool> isPermissionGranted() async {
    if (!Platform.isAndroid) return false;
    try {
      final granted = await _methodChannel.invokeMethod<bool>('isPermissionGranted');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openPermissionSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _methodChannel.invokeMethod<bool>('openSettings');
    } catch (_) {
      // Ignore if settings activity cannot be opened
    }
  }

  Future<List<IncomingPaymentNotification>> refreshRecent() async {
    if (!Platform.isAndroid) return recentNotifications;
    try {
      final raw = await _methodChannel.invokeMethod<List<dynamic>>('getRecentNotifications');
      if (raw != null) {
        for (final entry in raw.reversed) {
          if (entry is Map) {
            _record(IncomingPaymentNotification.fromMap(entry));
          }
        }
      }
    } catch (_) {
      // Keep existing in-memory list
    }
    return recentNotifications;
  }

  Future<void> clearRecent() async {
    _recent.clear();
    if (!Platform.isAndroid) return;
    try {
      await _methodChannel.invokeMethod<bool>('clearRecentNotifications');
    } catch (_) {
      // Ignore
    }
  }

  void simulateNotification(int amount) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final formatted = _formatDots(amount);
    final simulated = IncomingPaymentNotification(
      id: 'sim_$now',
      packageName: 'com.bca.merchant (simulasi)',
      title: 'Pembayaran QRIS Diterima',
      text: 'Dana sebesar Rp $formatted telah diterima di JIELS CHICKEN.',
      timestampMs: now,
      parsedAmount: amount,
      isLikelyIncoming: true,
      isSimulated: true,
    );
    _record(simulated);
    _controller.add(simulated);
  }

  static String _formatDots(int amount) {
    final digits = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buf.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) buf.write('.');
    }
    return buf.toString();
  }

  static bool isLikelyIncomingPayment(String text) {
    final lower = text.toLowerCase();
    const outgoingKeywords = [
      'transfer ke',
      'kirim ke',
      'bayar ke',
      'pembayaran ke',
      'debit',
      'keluar',
      'penarikan',
    ];
    for (final kw in outgoingKeywords) {
      if (lower.contains(kw)) return false;
    }

    const incomingKeywords = [
      'diterima',
      'terima',
      'masuk',
      'berhasil',
      'sukses',
      'pembayaran qris',
      'transaksi qris',
      'qris',
      'kredit',
      'credit',
      'received',
      'paid',
    ];
    for (final kw in incomingKeywords) {
      if (lower.contains(kw)) return true;
    }
    return false;
  }

  /// Extracts integer Rupiah amount from Indonesian notification text.
  /// Handles examples like: "Rp 35.000", "Rp35.000,00", "Rp. 15,000.00", "IDR 22.500".
  static int? parseRupiahAmount(String raw) {
    final regex = RegExp(
      r'(?:rp\.?|idr)\s*([0-9][0-9.,]*)',
      caseSensitive: false,
    );
    final match = regex.firstMatch(raw);
    if (match == null) return null;

    var numStr = match.group(1)!.trim();
    // Strip trailing punctuation like period at end of sentence
    numStr = numStr.replaceAll(RegExp(r'[.,]+$'), '');

    // Remove decimal cents such as ,00 or .00
    if (RegExp(r'[.,]\d{2}$').hasMatch(numStr)) {
      final lastSep = numStr.lastIndexOf(RegExp(r'[.,]'));
      final integerPart = numStr.substring(0, lastSep);
      // Only treat as decimals when there is at least one digit before it
      if (integerPart.isNotEmpty) {
        numStr = integerPart;
      }
    }

    final digitsOnly = numStr.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    final parsed = int.tryParse(digitsOnly);
    return (parsed != null && parsed > 0) ? parsed : null;
  }
}
