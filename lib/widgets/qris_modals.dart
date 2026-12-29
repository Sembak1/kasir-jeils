import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../utils/currency_formatter.dart';
import '../utils/qris_converter.dart';
import '../utils/theme.dart';

Future<String?> showQrisSetupDialog({
  required BuildContext context,
  required String currentPayload,
}) {
  return showDialog<String?>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _QrisSetupDialog(currentPayload: currentPayload),
  );
}

class _QrisSetupDialog extends StatefulWidget {
  final String currentPayload;

  const _QrisSetupDialog({required this.currentPayload});

  @override
  State<_QrisSetupDialog> createState() => _QrisSetupDialogState();
}

class _QrisSetupDialogState extends State<_QrisSetupDialog> {
  late final TextEditingController _controller;
  QrisParseResult? _feedback;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentPayload);
    if (widget.currentPayload.trim().isNotEmpty) {
      _feedback = QrisConverter.validateAndParse(widget.currentPayload);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _validate(String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _feedback = null;
      } else {
        _feedback = QrisConverter.validateAndParse(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _feedback != null && _feedback!.ok;
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.blue100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.qr_code_2_rounded, color: AppColors.jeilBlue),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Pengaturan QRIS Statis',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.of(context).pop(widget.currentPayload),
            icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tempel teks payload EMVCo dari QRIS statis toko (diawali 00...). Aplikasi mengubahnya menjadi QRIS dinamis secara offline.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.35),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                maxLines: 4,
                style: const TextStyle(fontSize: 12.5, fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  labelText: 'String QRIS Statis',
                  hintText: '00020101021126...',
                  alignLabelWithHint: true,
                ),
                onChanged: _validate,
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _feedback!.ok ? AppColors.successBg : AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _feedback!.ok
                          ? AppColors.success.withOpacity(0.35)
                          : AppColors.danger.withOpacity(0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _feedback!.ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                        size: 18,
                        color: _feedback!.ok ? AppColors.success : AppColors.danger,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _feedback!.ok
                              ? 'QRIS valid: ${_feedback!.merchantName}'
                                  '${_feedback!.merchantCity.isNotEmpty ? ' (${_feedback!.merchantCity})' : ''}'
                              : _feedback!.error,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _feedback!.ok ? AppColors.success : AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      actions: [
        if (widget.currentPayload.trim().isNotEmpty)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Hapus QRIS', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(widget.currentPayload),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: canSave ? () => Navigator.of(context).pop(_feedback!.payload) : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.jeilBlue,
            disabledBackgroundColor: AppColors.border,
          ),
          child: const Text('Simpan QRIS', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

Future<bool?> showQrisDisplayDialog({
  required BuildContext context,
  required QrisDynamicResult dynamicResult,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'QRIS Pembayaran',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.jeilBlue,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(ctx).pop(false),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                dynamicResult.merchantName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              if (dynamicResult.merchantCity.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    dynamicResult.merchantCity,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                child: QrImageView(
                  data: dynamicResult.payload,
                  version: QrVersions.auto,
                  size: 220,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                ),
              ),
              const SizedBox(height: 14),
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
                      'Total Tagihan',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyUtils.formatRupiah(dynamicResult.amount),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.jeilBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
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
                      onPressed: () => Navigator.of(ctx).pop(true),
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
    ),
  );
}
