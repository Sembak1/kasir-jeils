import 'package:flutter/material.dart';

import '../models/transaction_record.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';

class HistoryScreen extends StatelessWidget {
  final String selectedDate;
  final List<TransactionRecord> transactions;
  final Future<void> Function(String newDate) onDateChanged;
  final void Function(TransactionRecord tx) onPreviewReceipt;
  final Future<void> Function(String id) onDeleteTransaction;
  final Future<void> Function() onExportCsv;
  final Future<void> Function() onResetDailyHistory;

  const HistoryScreen({
    super.key,
    required this.selectedDate,
    required this.transactions,
    required this.onDateChanged,
    required this.onPreviewReceipt,
    required this.onDeleteTransaction,
    required this.onExportCsv,
    required this.onResetDailyHistory,
  });

  int get _totalOmzet => transactions.fold(0, (sum, tx) => sum + tx.total);
  int get _totalItems => transactions.fold(0, (sum, tx) => sum + tx.totalItems);

  Future<void> _pickDate(BuildContext context) async {
    final parts = selectedDate.split('-');
    final initial = parts.length == 3
        ? DateTime(
            int.tryParse(parts[0]) ?? DateTime.now().year,
            int.tryParse(parts[1]) ?? DateTime.now().month,
            int.tryParse(parts[2]) ?? DateTime.now().day,
          )
        : DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      await onDateChanged(DateTimeUtils.todayDateString(picked));
    }
  }

  Future<void> _confirmDeleteTx(BuildContext context, TransactionRecord tx) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Transaksi?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Nota #${tx.txNumber} (${CurrencyUtils.formatRupiah(tx.total)}) akan dihapus.'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onDeleteTransaction(tx.id);
    }
  }

  Future<void> _confirmResetDaily(BuildContext context) async {
    final formatted = DateTimeUtils.formatDisplayDate(selectedDate);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Reset Riwayat Harian?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Semua transaksi tanggal $formatted (${transactions.length} nota) akan dihapus. Transaksi pada tanggal lain tidak ikut terhapus.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Reset Tanggal Ini', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onResetDailyHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 560;
            final dateButton = OutlinedButton(
              onPressed: () => _pickDate(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.jeilBlue,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Row(
                mainAxisSize: isWide ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 16),
                  const SizedBox(width: 8),
                  if (!isWide)
                    const Text(
                      'Tanggal: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  Text(
                    DateTimeUtils.formatDisplayDate(selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  if (!isWide) const Spacer(),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMuted),
                ],
              ),
            );

            final exportBtn = FilledButton.icon(
              onPressed: transactions.isEmpty ? null : onExportCsv,
              icon: const Icon(Icons.download_rounded, size: 17),
              label: const Text(
                'Export CSV',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                disabledBackgroundColor: AppColors.border,
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );

            final resetBtn = OutlinedButton.icon(
              onPressed: transactions.isEmpty ? null : () => _confirmResetDaily(context),
              icon: const Icon(Icons.delete_sweep_rounded, size: 17),
              label: const Text(
                'Reset Harian',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: transactions.isEmpty ? AppColors.border : AppColors.danger,
                ),
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );

            if (isWide) {
              return Row(
                children: [
                  dateButton,
                  const Spacer(),
                  exportBtn,
                  const SizedBox(width: 8),
                  resetBtn,
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                dateButton,
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: exportBtn),
                    const SizedBox(width: 8),
                    Expanded(child: resetBtn),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 300;
            final cards = [
              _SummaryCard(
                label: 'Total Omzet',
                value: CurrencyUtils.formatRupiah(_totalOmzet),
                icon: Icons.account_balance_wallet_outlined,
                tintBg: AppColors.blue50,
                tintFg: AppColors.jeilBlue,
              ),
              _SummaryCard(
                label: 'Transaksi',
                value: '${transactions.length}',
                icon: Icons.receipt_long_outlined,
                tintBg: AppColors.orange50,
                tintFg: AppColors.orange700,
              ),
              _SummaryCard(
                label: 'Item Terjual',
                value: '$_totalItems',
                icon: Icons.ramen_dining_outlined,
                tintBg: AppColors.successBg,
                tintFg: AppColors.success,
              ),
            ];

            if (narrow) {
              return Column(
                children: [
                  cards[0],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: cards[1]),
                      const SizedBox(width: 8),
                      Expanded(child: cards[2]),
                    ],
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 10),
                Expanded(child: cards[1]),
                const SizedBox(width: 10),
                Expanded(child: cards[2]),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.receipt_long_outlined, size: 42, color: AppColors.textMuted),
                const SizedBox(height: 8),
                const Text(
                  'Belum ada transaksi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tidak ada riwayat penjualan pada tanggal ${DateTimeUtils.formatDisplayDate(selectedDate)}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else
          ...transactions.map(
            (tx) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              '#${tx.txNumber}',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.jeilBlue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${tx.time} WIB',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: tx.method == 'Tunai'
                                    ? AppColors.successBg
                                    : AppColors.blue100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                tx.method,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: tx.method == 'Tunai'
                                      ? AppColors.success
                                      : AppColors.jeilBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyUtils.formatRupiah(tx.total),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.orange700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tx.items.map((e) => '${e.name} (${e.qty}x)').join(', '),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  if (tx.note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Catatan: ${tx.note}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.orange700,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bayar ${CurrencyUtils.formatRupiah(tx.paid)} | Kembali ${CurrencyUtils.formatRupiah(tx.changeAmount)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => onPreviewReceipt(tx),
                        icon: const Icon(Icons.receipt_outlined, size: 16),
                        label: const Text('Struk', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'Hapus nota #${tx.txNumber}',
                        onPressed: () => _confirmDeleteTx(context, tx),
                        style: IconButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          backgroundColor: AppColors.dangerBg,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color tintBg;
  final Color tintFg;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tintBg,
    required this.tintFg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: tintBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 14, color: tintFg),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
