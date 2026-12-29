import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/menu_item.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';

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

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            existing == null ? 'Tambah Menu Baru' : 'Edit Menu',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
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
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: kMenuCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => category = value);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final price = CurrencyUtils.parseDigits(priceCtrl.text);
                if (name.isEmpty || price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nama menu dan harga lebih dari Rp 0 wajib diisi.'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.jeilBlue),
              child: Text(
                existing == null ? 'Simpan Menu' : 'Perbarui',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Menu?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Menu "${menu.name}" akan dihapus dari daftar menu.'),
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
      await onDeleteMenu(menu.id);
    }
  }

  Future<void> _confirmRestore(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Pulihkan Menu Default?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Daftar menu saat ini akan diganti kembali ke 11 menu default Kasir Jeil\'s.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.jeilOrange),
            child: const Text('Pulihkan', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await onRestoreDefaults();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Daftar Menu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _confirmRestore(context),
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text(
                      'Pulihkan Menu Default',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.orange700,
                      side: const BorderSide(color: AppColors.jeilOrange),
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openMenuForm(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Tambah Menu',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.jeilBlue,
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: menus.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.restaurant_menu_rounded, size: 42, color: AppColors.textMuted),
                        const SizedBox(height: 8),
                        const Text(
                          'Belum ada menu tersimpan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () => _confirmRestore(context),
                          style: FilledButton.styleFrom(backgroundColor: AppColors.jeilOrange),
                          child: const Text('Pulihkan Menu Default'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 20),
                  itemCount: menus.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final menu = menus[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppCategoryStyle.bgColor(menu.category),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              AppCategoryStyle.icon(menu.category),
                              size: 20,
                              color: AppCategoryStyle.fgColor(menu.category),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  menu.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Text(
                                      menu.category,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      CurrencyUtils.formatRupiah(menu.price),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.jeilBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit ${menu.name}',
                            onPressed: () => _openMenuForm(context, existing: menu),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.blue50,
                              foregroundColor: AppColors.jeilBlue,
                            ),
                            icon: const Icon(Icons.edit_rounded, size: 19),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Hapus ${menu.name}',
                            onPressed: () => _confirmDelete(context, menu),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.dangerBg,
                              foregroundColor: AppColors.danger,
                            ),
                            icon: const Icon(Icons.delete_outline_rounded, size: 19),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
