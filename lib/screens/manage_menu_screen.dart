import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/menu_item.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';
import '../widgets/confirm_dialog.dart';

class ManageMenuScreen extends StatelessWidget {
  final List<MenuItemModel> menus;
  final Future<void> Function(MenuItemModel menu) onSaveMenu;
  final Future<void> Function(String id) onDeleteMenu;
  final Future<void> Function() onRestoreDefaults;

  const ManageMenuScreen({
    super.key,
    required this.menus,
    required this.onSaveMenu,
    required this.onDeleteMenu,
    required this.onRestoreDefaults,
  });

  Future<void> _openMenuForm(BuildContext context, {MenuItemModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? CurrencyUtils.formatNumber(existing.price) : '',
    );
    var category = existing?.category ?? 'Soto';
    String? error;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.blue100,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          existing == null ? Icons.add_rounded : Icons.edit_rounded,
                          color: AppColors.jeilBlue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          existing == null ? 'Tambah Menu Baru' : 'Edit Menu',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 0; i < kMenuCategories.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _CategoryOption(
                            category: kMenuCategories[i],
                            selected: category == kMenuCategories[i],
                            onTap: () => setDialogState(() => category = kMenuCategories[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Menu',
                      hintText: 'Contoh: Soto Ayam Lamongan',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      RupiahInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Harga (Rp)',
                      hintText: '15.000',
                      prefixText: 'Rp ',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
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
                          child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final name = nameCtrl.text.trim();
                            final price = CurrencyUtils.parseDigits(priceCtrl.text);
                            if (name.isEmpty || price <= 0) {
                              setDialogState(
                                () => error = 'Isi nama menu dan harga lebih dari Rp 0.',
                              );
                              return;
                            }
                            Navigator.of(ctx).pop(true);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.jeilBlue,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            existing == null ? 'Simpan Menu' : 'Perbarui',
                            style: const TextStyle(fontWeight: FontWeight.w800),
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
      ),
    );

    if (saved == true) {
      final menu = MenuItemModel(
        id: existing?.id ?? 'm_${DateTime.now().millisecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        price: CurrencyUtils.parseDigits(priceCtrl.text),
        category: category,
      );
      await onSaveMenu(menu);
    }

    nameCtrl.dispose();
    priceCtrl.dispose();
  }

  Future<void> _confirmDelete(BuildContext context, MenuItemModel menu) async {
    final ok = await showConfirmDialog(
      context: context,
      icon: Icons.delete_outline_rounded,
      tone: AppColors.danger,
      toneBackground: AppColors.dangerBg,
      title: 'Hapus Menu?',
      message: 'Menu ini akan dihapus dari daftar Kasir.',
      details: [
        ConfirmDetail('Menu', menu.name),
        ConfirmDetail('Harga', CurrencyUtils.formatRupiah(menu.price)),
      ],
      note: 'Riwayat transaksi yang sudah tersimpan tidak ikut berubah.',
      confirmLabel: 'Ya, Hapus',
    );
    if (ok) await onDeleteMenu(menu.id);
  }

  Future<void> _confirmRestore(BuildContext context) async {
    final ok = await showConfirmDialog(
      context: context,
      icon: Icons.restore_rounded,
      tone: AppColors.jeilOrange,
      toneBackground: AppColors.orange100,
      title: 'Pulihkan Menu Default?',
      message: "Daftar menu saat ini diganti dengan 11 menu bawaan Kasir Jeil's.",
      note: 'Menu tambahan dan perubahan harga yang Anda buat akan hilang.',
      confirmLabel: 'Pulihkan',
    );
    if (ok) await onRestoreDefaults();
  }

  @override
  Widget build(BuildContext context) {
    final sorted = sortMenusByCategory(menus);

    return Column(
      children: [
        Container(
          color: AppColors.background,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kelola Menu',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 1),
                        Text(
                          'Ketuk menu untuk mengubah nama atau harga.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.blue100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${menus.length} menu',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.jeilBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _openMenuForm(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(
                        'Tambah Menu',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.jeilBlue,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmRestore(context),
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: const Text(
                        'Menu Default',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.orange700,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.jeilOrange),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: menus.isEmpty
              ? _EmptyMenus(onRestore: () => _confirmRestore(context))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 20),
                  children: [
                    for (final category in kMenuCategories)
                      ..._buildSection(
                        context,
                        category,
                        sorted.where((m) => m.category == category).toList(),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _buildSection(
    BuildContext context,
    String category,
    List<MenuItemModel> items,
  ) {
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 10, 2, 6),
        child: Row(
          children: [
            Icon(
              AppCategoryStyle.icon(category),
              size: 16,
              color: AppCategoryStyle.fgColor(category),
            ),
            const SizedBox(width: 6),
            Text(
              category,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${items.length} menu',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, indent: 58, color: AppColors.border),
              _MenuRow(
                menu: items[i],
                onEdit: () => _openMenuForm(context, existing: items[i]),
                onDelete: () => _confirmDelete(context, items[i]),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _MenuRow extends StatelessWidget {
  final MenuItemModel menu;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MenuRow({required this.menu, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppCategoryStyle.bgColor(menu.category),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                AppCategoryStyle.icon(menu.category),
                size: 18,
                color: AppCategoryStyle.fgColor(menu.category),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    CurrencyUtils.formatRupiah(menu.price),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.blue800,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit ${menu.name}',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.jeilBlue),
            ),
            IconButton(
              tooltip: 'Hapus ${menu.name}',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.danger),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryOption extends StatelessWidget {
  final String category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryOption({required this.category, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppCategoryStyle.bgColor(category) : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppCategoryStyle.fgColor(category) : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                AppCategoryStyle.icon(category),
                size: 15,
                color: selected ? AppCategoryStyle.fgColor(category) : AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppCategoryStyle.fgColor(category) : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMenus extends StatelessWidget {
  final VoidCallback onRestore;

  const _EmptyMenus({required this.onRestore});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.restaurant_menu_rounded, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 8),
            const Text(
              'Belum ada menu tersimpan',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tambah menu baru atau pulihkan 11 menu bawaan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRestore,
              style: FilledButton.styleFrom(backgroundColor: AppColors.jeilOrange),
              child: const Text('Pulihkan Menu Default'),
            ),
          ],
        ),
      ),
    );
  }
}
