import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_jeils/models/menu_item.dart';
import 'package:kasir_jeils/models/transaction_record.dart';
import 'package:kasir_jeils/services/export_service.dart';
import 'package:kasir_jeils/services/qris_notification_service.dart';
import 'package:kasir_jeils/utils/currency_formatter.dart';
import 'package:kasir_jeils/utils/qris_converter.dart';

void main() {
  group('CurrencyUtils', () {
    test('formats Rupiah numbers with thousand dots', () {
      expect(CurrencyUtils.formatNumber(500), '500');
      expect(CurrencyUtils.formatNumber(22500), '22.500');
      expect(CurrencyUtils.formatNumber(50000), '50.000');
      expect(CurrencyUtils.formatRupiah(15000), 'Rp 15.000');
    });

    test('computes dynamic quick cash suggestions above total', () {
      expect(CurrencyUtils.quickCashSuggestions(15000), [20000, 25000, 30000]);
      expect(CurrencyUtils.quickCashSuggestions(45000), [50000, 75000, 100000]);
    });
  });

  group('QrisConverter', () {
    test('converts static EMVCo QRIS to dynamic with tag 54 and valid CRC', () {
      const bodyWithoutCrc =
          '00020101021126590014ID.CO.QRIS.WWW01189360099900000000010215ID10200300400505204581253033605802ID5912KASIR JEIL S6008SURABAYA6304';
      final staticCrc = QrisConverter.crc16CcittFalse(bodyWithoutCrc);
      final staticPayload = '$bodyWithoutCrc$staticCrc';

      final parsed = QrisConverter.validateAndParse(staticPayload);
      expect(parsed.ok, isTrue);
      expect(parsed.merchantName, 'KASIR JEIL S');
      expect(parsed.merchantCity, 'SURABAYA');

      final dynamicRes = QrisConverter.toDynamic(staticPayload, 37000);
      expect(dynamicRes.ok, isTrue);
      expect(dynamicRes.payload.contains('010212'), isTrue);
      expect(dynamicRes.payload.contains('540537000'), isTrue);

      final recheck = QrisConverter.validateAndParse(dynamicRes.payload);
      expect(recheck.ok, isTrue);
      expect(recheck.pointOfInitiation, '12');
    });

    test('rejects invalid CRC checksum', () {
      const bad =
          '00020101021153033605802ID5912KASIR JEIL S6008SURABAYA63040000';
      final parsed = QrisConverter.validateAndParse(bad);
      expect(parsed.ok, isFalse);
    });
  });

  group('sortMenusByCategory', () {
    test('orders Soto, then Minuman, then Tambahan preserving inner order', () {
      final sorted = sortMenusByCategory(kDefaultMenus);
      final categories = sorted.map((m) => m.category).toList();
      expect(
        categories,
        [
          'Soto', 'Soto', 'Soto',
          'Minuman', 'Minuman', 'Minuman',
          'Tambahan', 'Tambahan', 'Tambahan', 'Tambahan', 'Tambahan',
        ],
      );
      expect(sorted.first.name, 'Soto Ayam Lamongan');
      expect(sorted[3].name, 'Es Teh Manis');
      expect(sorted[6].name, 'Nasi Putih');
    });
  });

  group('ExportService', () {
    test('builds clean CSV header without UTF-8 BOM', () async {
      final csv = await ExportService.buildCsvContent([
        const TransactionRecord(
          id: 'tx_1',
          txNumber: 'JL-001',
          date: '2026-12-31',
          time: '08:19',
          method: 'Tunai',
          note: '',
          total: 5000,
          paid: 5000,
          changeAmount: 0,
          totalItems: 1,
          items: [
            TransactionItemRecord(
              transactionId: 'tx_1',
              menuId: 'd1',
              name: 'Es Teh Manis',
              price: 5000,
              qty: 1,
            ),
          ],
        ),
      ]);
      expect(csv.startsWith('\uFEFF'), isFalse);
      expect(csv.startsWith('No;No. Nota;Tanggal;Waktu (WIB);'), isTrue);
      expect(csv.contains('JL-001;2026-12-31;08:19;"Es Teh Manis (1x)";1;"-";Tunai;5000;5000;0'), isTrue);
    });
  });

  group('QrisNotificationService', () {
    test('parses Indonesian Rupiah amounts accurately from BCA notification text', () {
      expect(
        QrisNotificationService.parseRupiahAmount('Pembayaran QRIS sebesar Rp 35.000 diterima'),
        35000,
      );
      expect(
        QrisNotificationService.parseRupiahAmount('Dana masuk Rp15.000,00 di JIELS CHICKEN'),
        15000,
      );
      expect(
        QrisNotificationService.parseRupiahAmount('Received IDR 22,500.00 via QRIS'),
        22500,
      );
      expect(
        QrisNotificationService.parseRupiahAmount('QRIS Rp. 5.000 berhasil'),
        5000,
      );
    });

    test('distinguishes incoming payments from outgoing transfers', () {
      expect(
        QrisNotificationService.isLikelyIncomingPayment('Pembayaran QRIS Rp 15.000 diterima'),
        isTrue,
      );
      expect(
        QrisNotificationService.isLikelyIncomingPayment('Transfer ke Budi sebesar Rp 50.000 berhasil'),
        isFalse,
      );
    });
  });
}
