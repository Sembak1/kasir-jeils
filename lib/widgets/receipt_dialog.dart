import 'package:flutter/material.dart';

import '../models/transaction_record.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';

Future<void> showReceiptDialog({
  required BuildContext context,
  required TransactionRecord transaction,
  required String paperSize,
  required Future<void> Function(String newSize) onPaperSizeChanged,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _ReceiptDialog(
      transaction: transaction,
      initialPaperSize: paperSize,
      onPaperSizeChanged: onPaperSizeChanged,
    ),
  );
}

class _ReceiptDialog extends StatefulWidget {
  final TransactionRecord transaction;
  final String initialPaperSize;
  final Future<void> Function(String newSize) onPaperSizeChanged;

  const _ReceiptDialog({
    required this.transaction,
    required this.initialPaperSize,
    required this.onPaperSizeChanged,
  });

  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<_ReceiptDialog> {
  late String _paperSize;

  @override
  void initState() {
    super.initState();
    _paperSize = widget.initialPaperSize == '80mm' ? '80mm' : '58mm';
  }

  Future<void> _selectPaper(String size) async {
    setState(() => _paperSize = size);
    await widget.onPaperSizeChanged(size);
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final receiptWidth = _paperSize == '80mm' ? 320.0 : 250.0;

    return Dialog(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pratinjau Struk',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      children: ['58mm', '80mm'].map((size) {
                        final active = _paperSize == size;
                        return InkWell(
                          onTap: () => _selectPaper(size),
                          borderRadius: BorderRadius.circular(7),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: active ? AppColors.jeilBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              size,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: receiptWidth,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DefaultTextStyle(
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: AppColors.textPrimary,
                        fontSize: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            "KASIR JEIL'S",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Soto Ayam dan Sapi',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '--------------------------------',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                          Text(
                            '#${tx.txNumber}  ${DateTimeUtils.formatDisplayDate(tx.date)} ${tx.time} WIB',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          const Divider(height: 1, thickness: 1, color: AppColors.border),
                          const SizedBox(height: 8),
                          ...tx.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.name}\n${item.qty} x ${CurrencyUtils.formatNumber(item.price)}',
                                      style: const TextStyle(fontSize: 11.5, height: 1.25),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    CurrencyUtils.formatNumber(item.subtotal),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (tx.note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.orange50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Catatan: ${tx.note}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.orange700,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          const Divider(height: 1, thickness: 1, color: AppColors.border),
                          const SizedBox(height: 8),
                          _ReceiptRow(
                            label: 'TOTAL',
                            value: CurrencyUtils.formatRupiah(tx.total),
                            bold: true,
                          ),
                          const SizedBox(height: 4),
                          _ReceiptRow(
                            label: 'Bayar (${tx.method})',
                            value: CurrencyUtils.formatRupiah(tx.paid),
                          ),
                          const SizedBox(height: 4),
                          _ReceiptRow(
                            label: 'Kembalian',
                            value: CurrencyUtils.formatRupiah(tx.changeAmount),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Terima kasih atas kunjungan Anda!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.jeilBlue,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Selesai', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 13 : 11.5,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: AppColors.textPrimary,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
