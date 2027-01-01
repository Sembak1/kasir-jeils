import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/cart_item.dart';
import '../services/qris_notification_service.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';
import 'qris_modals.dart';

class CartPanel extends StatelessWidget {
  final List<CartItemModel> cart;
  final String note;
  final String paymentMethod;
  final int cashReceived;
  final bool qrisConfirmed;
  final bool notifPermissionGranted;
  final IncomingPaymentNotification? matchedQrisNotif;
  final TextEditingController noteController;
  final TextEditingController cashController;
  final VoidCallback? onClose;
  final VoidCallback onClearCart;
  final void Function(String menuId, int delta) onUpdateQty;
  final void Function(String menuId) onRemoveItem;
  final void Function(String value) onNoteChanged;
  final void Function(String method) onPaymentMethodChanged;
  final void Function(int amount) onCashChanged;
  final VoidCallback onClearCash;
  final void Function(bool confirmed) onQrisConfirmedChanged;
  final VoidCallback onOpenQrisSetup;
  final VoidCallback onOpenQrisDisplay;
  final VoidCallback onCheckout;

  const CartPanel({
    super.key,
    required this.cart,
    required this.note,
    required this.paymentMethod,
    required this.cashReceived,
    required this.qrisConfirmed,
    required this.notifPermissionGranted,
    this.matchedQrisNotif,
    required this.noteController,
    required this.cashController,
    this.onClose,
    required this.onClearCart,
    required this.onUpdateQty,
    required this.onRemoveItem,
    required this.onNoteChanged,
    required this.onPaymentMethodChanged,
    required this.onCashChanged,
    required this.onClearCash,
    required this.onQrisConfirmedChanged,
    required this.onOpenQrisSetup,
    required this.onOpenQrisDisplay,
    required this.onCheckout,
  });

  int get _total => cart.fold(0, (sum, item) => sum + item.subtotal);
  int get _totalQty => cart.fold(0, (sum, item) => sum + item.qty);

  @override
  Widget build(BuildContext context) {
    final total = _total;
    final canCheckout = _canCheckout(total);

    return Container(
      color: AppColors.surface,
      child: Column(
        children: [
          _buildHeader(),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCartItemsList(),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 1,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Pesanan (opsional)',
                      hintText: 'Contoh: tanpa seledri, sambal pisah',
                      prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                      isDense: true,
                    ),
                    onChanged: onNoteChanged,
                  ),
                  const SizedBox(height: 14),
                  _buildTotalBox(total),
                  const SizedBox(height: 12),
                  _buildPaymentSwitch(),
                  const SizedBox(height: 12),
                  if (paymentMethod == 'Tunai')
                    _buildCashSection(total)
                  else
                    _buildQrisSection(total),
                ],
              ),
            ),
          ),
          _buildPinnedFooter(canCheckout),
        ],
      ),
    );
  }

  bool _canCheckout(int total) {
    if (cart.isEmpty || total <= 0) return false;
    if (paymentMethod == 'Tunai') {
      return cashReceived >= total;
    }
    return qrisConfirmed;
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: AppColors.jeilBlue,
      child: Row(
        children: [
          const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Pesanan Saat Ini',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.jeilOrange,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$_totalQty item',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (cart.isNotEmpty) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Kosongkan keranjang',
              onPressed: onClearCart,
              style: IconButton.styleFrom(
                minimumSize: const Size(38, 38),
                foregroundColor: Colors.white70,
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
          ],
          if (onClose != null) ...[
            const SizedBox(width: 2),
            IconButton(
              tooltip: 'Tutup panel keranjang',
              onPressed: onClose,
              style: IconButton.styleFrom(
                minimumSize: const Size(38, 38),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded, size: 22),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCartItemsList() {
    if (cart.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            Icon(Icons.shopping_basket_outlined, size: 36, color: AppColors.textMuted),
            SizedBox(height: 8),
            Text(
              'Keranjang masih kosong',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Ketuk menu untuk menambahkan pesanan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return Column(
      children: cart.map((item) {
        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${CurrencyUtils.formatRupiah(item.price)} x ${item.qty} = ${CurrencyUtils.formatRupiah(item.subtotal)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blue800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _QtyButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Kurangi ${item.name}',
                    onTap: () => onUpdateQty(item.menuId, -1),
                    bgColor: Colors.white,
                    fgColor: AppColors.textPrimary,
                  ),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${item.qty}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  _QtyButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Tambah ${item.name}',
                    onTap: () => onUpdateQty(item.menuId, 1),
                    bgColor: AppColors.blue100,
                    fgColor: AppColors.jeilBlue,
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    tooltip: 'Hapus ${item.name}',
                    onPressed: () => onRemoveItem(item.menuId),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                      foregroundColor: AppColors.textMuted,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 17),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTotalBox(int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.blue50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.blue100),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Total Bayar',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            CurrencyUtils.formatRupiah(total),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: AppColors.jeilBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSwitch() {
    return Row(
      children: [
        Expanded(
          child: _MethodButton(
            label: 'Tunai',
            icon: Icons.payments_outlined,
            active: paymentMethod == 'Tunai',
            onTap: () => onPaymentMethodChanged('Tunai'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MethodButton(
            label: 'QRIS',
            icon: Icons.qr_code_2_rounded,
            active: paymentMethod == 'QRIS',
            onTap: () => onPaymentMethodChanged('QRIS'),
          ),
        ),
      ],
    );
  }

  Widget _buildCashSection(int total) {
    final quickAmounts = CurrencyUtils.quickCashSuggestions(total);
    final diff = cashReceived - total;
    final hasInput = cashReceived > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: cashController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            RupiahInputFormatter(),
          ],
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            labelText: 'Uang Diterima (Rp)',
            hintText: '0',
            prefixText: 'Rp ',
            prefixStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
            suffixIcon: hasInput
                ? IconButton(
                    tooltip: 'Hapus nominal',
                    onPressed: onClearCash,
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  )
                : null,
          ),
          onChanged: (raw) => onCashChanged(CurrencyUtils.parseDigits(raw)),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _QuickCashChip(
              label: 'Uang Pas',
              isPrimary: true,
              onTap: total > 0 ? () => onCashChanged(total) : null,
            ),
            ...quickAmounts.map(
              (amount) => _QuickCashChip(
                label: CurrencyUtils.formatNumber(amount),
                onTap: () => onCashChanged(amount),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: !hasInput
                ? AppColors.background
                : (diff < 0 ? AppColors.dangerBg : AppColors.successBg),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: !hasInput
                  ? AppColors.border
                  : (diff < 0
                      ? AppColors.danger.withOpacity(0.35)
                      : AppColors.success.withOpacity(0.35)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kembalian',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                !hasInput
                    ? 'Rp 0'
                    : (diff < 0
                        ? 'Kurang ${CurrencyUtils.formatRupiah(diff.abs())}'
                        : CurrencyUtils.formatRupiah(diff)),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: !hasInput
                      ? AppColors.textMuted
                      : (diff < 0 ? AppColors.danger : AppColors.success),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQrisSection(int total) {
    final hasMatch = matchedQrisNotif != null && total > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.successBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'QRIS Statis Asli',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '$kStaticQrisMerchant • BCA',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: total > 0 ? onOpenQrisDisplay : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 1.2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: Image.asset(
                      kStaticQrisAsset,
                      width: double.infinity,
                      fit: BoxFit.contain,
                      semanticLabel: 'QRIS Statis Asli JIELS CHICKEN',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.blue50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.blue100),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nominal yang diinput:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      total > 0 ? CurrencyUtils.formatRupiah(total) : 'Rp 0',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.jeilBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: total > 0 ? onOpenQrisDisplay : null,
                      icon: const Icon(Icons.fullscreen_rounded, size: 17),
                      label: const Text(
                        'Layar Penuh',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.blue600,
                        minimumSize: const Size(0, 38),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onOpenQrisSetup,
                      icon: const Icon(Icons.notifications_active_outlined, size: 16),
                      label: const Text(
                        'Notif BCA',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        minimumSize: const Size(0, 38),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onOpenQrisSetup,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: hasMatch
                  ? AppColors.successBg
                  : (notifPermissionGranted ? AppColors.blue50 : AppColors.orange50),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasMatch
                    ? AppColors.success.withOpacity(0.45)
                    : (notifPermissionGranted
                        ? AppColors.blue100
                        : AppColors.jeilOrange.withOpacity(0.45)),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasMatch
                      ? Icons.verified_rounded
                      : (notifPermissionGranted
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined),
                  size: 17,
                  color: hasMatch
                      ? AppColors.success
                      : (notifPermissionGranted ? AppColors.jeilBlue : AppColors.orange700),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasMatch
                        ? 'Notif BCA masuk: ${CurrencyUtils.formatRupiah(matchedQrisNotif!.parsedAmount ?? total)} (${matchedQrisNotif!.formattedTime})'
                        : (notifPermissionGranted
                            ? (total > 0
                                ? 'Menunggu notif BCA ${CurrencyUtils.formatRupiah(total)}...'
                                : 'Pembaca notif BCA aktif')
                            : 'Akses notif BCA belum aktif. Ketuk untuk atur.'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: hasMatch
                          ? AppColors.success
                          : (notifPermissionGranted ? AppColors.jeilBlue : AppColors.orange700),
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => onQrisConfirmedChanged(!qrisConfirmed),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: qrisConfirmed ? AppColors.successBg : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: qrisConfirmed
                    ? AppColors.success.withOpacity(0.5)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: qrisConfirmed,
                  activeColor: AppColors.success,
                  onChanged: (v) => onQrisConfirmedChanged(v ?? false),
                ),
                const Expanded(
                  child: Text(
                    'Pembayaran QRIS sudah masuk',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPinnedFooter(bool canCheckout) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: canCheckout ? onCheckout : null,
            icon: const Icon(Icons.check_circle_rounded, size: 20),
            label: const Text(
              'Selesaikan Transaksi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.jeilOrange,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.border,
              disabledForegroundColor: AppColors.textMuted,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color bgColor;
  final Color fgColor;

  const _QtyButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 16, color: fgColor),
          ),
        ),
      ),
    );
  }
}

class _MethodButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _MethodButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.blue600 : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? AppColors.blue600 : AppColors.border,
              width: active ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: active ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickCashChip extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback? onTap;

  const _QuickCashChip({
    required this.label,
    this.isPrimary = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? AppColors.blue100 : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isPrimary ? AppColors.blue600.withOpacity(0.4) : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: onTap == null
                  ? AppColors.textMuted
                  : (isPrimary ? AppColors.jeilBlue : AppColors.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
