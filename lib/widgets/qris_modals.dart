import 'dart:async';

import 'package:flutter/material.dart';

import '../services/qris_notification_service.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';

const String kStaticQrisAsset = 'assets/qris/qris_static.jpg';
const String kStaticQrisMerchant = 'JIELS CHICKEN';
const String kStaticQrisNmid = 'ID1025407845979';

Future<void> showQrisSetupDialog({
  required BuildContext context,
  required int currentCartTotal,
  required VoidCallback onPermissionChanged,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _QrisSettingsDialog(
      currentCartTotal: currentCartTotal,
      onPermissionChanged: onPermissionChanged,
    ),
  );
}

class _QrisSettingsDialog extends StatefulWidget {
  final int currentCartTotal;
  final VoidCallback onPermissionChanged;

  const _QrisSettingsDialog({
    required this.currentCartTotal,
    required this.onPermissionChanged,
  });

  @override
  State<_QrisSettingsDialog> createState() => _QrisSettingsDialogState();
}

class _QrisSettingsDialogState extends State<_QrisSettingsDialog> with WidgetsBindingObserver {
  final _service = QrisNotificationService.instance;
  bool _granted = false;
  List<IncomingPaymentNotification> _recent = [];
  StreamSubscription<IncomingPaymentNotification>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _sub = _service.stream.listen((_) {
      if (!mounted) return;
      setState(() => _recent = _service.recentNotifications);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    final granted = await _service.isPermissionGranted();
    final recent = await _service.refreshRecent();
    if (!mounted) return;
    setState(() {
      _granted = granted;
      _recent = recent;
    });
    widget.onPermissionChanged();
  }

  @override
  Widget build(BuildContext context) {
    final testAmount = widget.currentCartTotal > 0 ? widget.currentCartTotal : 15000;
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.blue100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.notifications_active_rounded, color: AppColors.jeilBlue, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Pengaturan Notif BCA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              kStaticQrisAsset,
                              width: 52,
                              height: 70,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  kStaticQrisMerchant,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'NMID: $kStaticQrisNmid',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'BCA',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.blue800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _granted ? AppColors.successBg : AppColors.orange50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _granted
                              ? AppColors.success.withOpacity(0.4)
                              : AppColors.jeilOrange.withOpacity(0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _granted ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                                size: 19,
                                color: _granted ? AppColors.success : AppColors.orange700,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _granted
                                      ? 'Akses Notifikasi Aktif'
                                      : 'Akses Notifikasi Belum Aktif',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _granted ? AppColors.success : AppColors.orange700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _granted
                                ? 'Notifikasi pembayaran masuk dari aplikasi BCA / QRIS di HP ini akan langsung terbaca otomatis dan offline.'
                                : 'Aktifkan izin "Kasir Jeil\'s Pembaca Notif QRIS BCA" di Pengaturan Android agar notif masuk dari BCA bisa langsung terdeteksi.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () async {
                                    await _service.openPermissionSettings();
                                  },
                                  icon: const Icon(Icons.settings_rounded, size: 17),
                                  label: Text(
                                    _granted ? 'Buka Pengaturan' : 'Aktifkan Sekarang',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _granted ? AppColors.jeilBlue : AppColors.jeilOrange,
                                    minimumSize: const Size(0, 40),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () {
                                  _service.simulateNotification(testAmount);
                                },
                                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                label: const Text(
                                  'Tes Notif',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.jeilBlue,
                                  side: const BorderSide(color: AppColors.blue600),
                                  minimumSize: const Size(0, 40),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Log Notifikasi Terdeteksi',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (_recent.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              await _service.clearRecent();
                              if (!mounted) return;
                              setState(() => _recent = []);
                            },
                            child: const Text('Bersihkan', style: TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (_recent.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'Belum ada notifikasi BCA/QRIS tertangkap. Coba tekan "Tes Notif" atau tunggu pembayaran asli masuk.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.35),
                        ),
                      )
                    else
                      ..._recent.take(6).map(
                            (n) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title.isEmpty ? n.packageName : n.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${n.formattedTime} WIB',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    n.text,
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.packageName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                                        ),
                                      ),
                                      if (n.parsedAmount != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: n.isLikelyIncoming ? AppColors.successBg : AppColors.blue50,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            CurrencyUtils.formatRupiah(n.parsedAmount!),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: n.isLikelyIncoming ? AppColors.success : AppColors.jeilBlue,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.jeilBlue,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool?> showQrisDisplayDialog({
  required BuildContext context,
  required int amount,
  required bool initialNotifMatched,
  required IncomingPaymentNotification? initialMatchedNotif,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _QrisDisplayDialog(
      amount: amount,
      initialNotifMatched: initialNotifMatched,
      initialMatchedNotif: initialMatchedNotif,
    ),
  );
}

class _QrisDisplayDialog extends StatefulWidget {
  final int amount;
  final bool initialNotifMatched;
  final IncomingPaymentNotification? initialMatchedNotif;

  const _QrisDisplayDialog({
    required this.amount,
    required this.initialNotifMatched,
    required this.initialMatchedNotif,
  });

  @override
  State<_QrisDisplayDialog> createState() => _QrisDisplayDialogState();
}

class _QrisDisplayDialogState extends State<_QrisDisplayDialog> {
  StreamSubscription<IncomingPaymentNotification>? _sub;
  late bool _matched;
  IncomingPaymentNotification? _matchedNotif;

  @override
  void initState() {
    super.initState();
    _matched = widget.initialNotifMatched;
    _matchedNotif = widget.initialMatchedNotif;
    _sub = QrisNotificationService.instance.stream.listen((notif) {
      if (!mounted) return;
      if (notif.isLikelyIncoming && notif.parsedAmount == widget.amount) {
        setState(() {
          _matched = true;
          _matchedNotif = notif;
        });
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QRIS Pembayaran',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.jeilBlue,
                          ),
                        ),
                        Text(
                          '$kStaticQrisMerchant • NMID $kStaticQrisNmid',
                          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(_matched ? true : false),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border, width: 1.2),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  kStaticQrisAsset,
                  fit: BoxFit.contain,
                  semanticLabel: 'QRIS JIELS CHICKEN',
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.blue50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.blue100),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Minta pembeli memasukkan nominal:',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyUtils.formatRupiah(widget.amount),
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        color: AppColors.jeilBlue,
                      ),
                    ),
                  ],
                ),
              ),
              if (_matched && _matchedNotif != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.success.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: AppColors.success, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Notif BCA masuk: ${CurrencyUtils.formatRupiah(_matchedNotif!.parsedAmount ?? widget.amount)}'
                          ' (${_matchedNotif!.formattedTime} WIB)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(_matched ? true : false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('Dana Masuk', style: TextStyle(fontWeight: FontWeight.w800)),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pop-up notifikasi pembayaran QRIS / BCA yang baru masuk.
/// Mengembalikan `true` jika pengguna memilih tombol "Lihat Struk".
Future<bool> showPaymentReceivedPopup({
  required BuildContext context,
  required IncomingPaymentNotification notification,
  required int cartTotal,
  required bool matchesCartTotal,
  String? completedTxNumber,
}) async {
  final amount = notification.parsedAmount;
  final autoCompleted = completedTxNumber != null && completedTxNumber.isNotEmpty;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    color: AppColors.successBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: AppColors.success,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                (matchesCartTotal || autoCompleted)
                    ? 'Pembayaran QRIS Masuk!'
                    : 'Notif Pembayaran BCA',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              if (amount != null)
                Text(
                  CurrencyUtils.formatRupiah(amount),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.success,
                  ),
                ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            kStaticQrisMerchant,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${notification.formattedTime} WIB',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.text,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (autoCompleted) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.success.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, size: 17, color: AppColors.success),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Transaksi #$completedTxNumber selesai & otomatis masuk ke Riwayat.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (cartTotal > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: matchesCartTotal ? AppColors.successBg : AppColors.orange50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: matchesCartTotal
                          ? AppColors.success.withOpacity(0.4)
                          : AppColors.jeilOrange.withOpacity(0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        matchesCartTotal ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                        size: 16,
                        color: matchesCartTotal ? AppColors.success : AppColors.orange700,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          matchesCartTotal
                              ? 'Cocok dengan total pesanan (${CurrencyUtils.formatRupiah(cartTotal)}).'
                              : 'Berbeda dengan total pesanan (${CurrencyUtils.formatRupiah(cartTotal)}). Periksa kembali.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: matchesCartTotal ? AppColors.success : AppColors.orange700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (autoCompleted)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          side: const BorderSide(color: AppColors.border),
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                        label: const Text('Lihat Struk', style: TextStyle(fontWeight: FontWeight.w800)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                )
              else
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  style: FilledButton.styleFrom(
                    backgroundColor: matchesCartTotal ? AppColors.success : AppColors.jeilBlue,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'OK, Mengerti',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}
