import 'package:flutter/services.dart';

class CurrencyUtils {
  CurrencyUtils._();

  static String formatNumber(int amount) {
    final safe = amount < 0 ? 0 : amount;
    final digits = safe.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  static String formatRupiah(int amount) {
    if (amount < 0) {
      return '-Rp ${formatNumber(amount.abs())}';
    }
    return 'Rp ${formatNumber(amount)}';
  }

  static int parseDigits(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'\D'), '');
    if (cleaned.isEmpty) return 0;
    return int.tryParse(cleaned) ?? 0;
  }

  static List<int> quickCashSuggestions(int total) {
    const presets = [
      5000,
      10000,
      20000,
      25000,
      30000,
      50000,
      75000,
      100000,
      150000,
      200000,
    ];
    final suggestions = <int>[];
    if (total > 0) {
      for (final amount in presets) {
        if (amount > total) {
          suggestions.add(amount);
          if (suggestions.length == 3) break;
        }
      }
    }
    const defaults = [20000, 50000, 100000];
    for (final amount in defaults) {
      if (suggestions.length == 3) break;
      if (!suggestions.contains(amount)) {
        suggestions.add(amount);
      }
    }
    return suggestions;
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    // Strip leading zeros while keeping a single zero if typed alone
    final parsed = int.tryParse(digits) ?? 0;
    if (parsed == 0) {
      return const TextEditingValue(text: '');
    }
    final formatted = CurrencyUtils.formatNumber(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class DateTimeUtils {
  DateTimeUtils._();

  static String todayDateString([DateTime? now]) {
    final d = now ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String currentTimeWib([DateTime? now]) {
    final wib = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));
    final h = wib.hour.toString().padLeft(2, '0');
    final min = wib.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }

  static String formatDisplayDate(String yyyyMmDd) {
    final parts = yyyyMmDd.split('-');
    if (parts.length != 3) return yyyyMmDd;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final m = int.tryParse(parts[1]) ?? 1;
    final monthName = (m >= 1 && m <= 12) ? months[m - 1] : parts[1];
    final day = int.tryParse(parts[2]) ?? 1;
    return '$day $monthName ${parts[0]}';
  }
}
