import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../models/menu_item.dart';
import '../services/qris_notification_service.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';
import '../widgets/cart_panel.dart';

class PosScreen extends StatelessWidget {
  final List<MenuItemModel> menus;
  final List<CartItemModel> cart;
  final String selectedCategory;
  final String searchQuery;
  final String note;
  final String paymentMethod;
  final int cashReceived;
  final bool qrisConfirmed;
  final bool notifPermissionGranted;
  final IncomingPaymentNotification? matchedQrisNotif;
  final TextEditingController searchController;
  final TextEditingController noteController;
  final TextEditingController cashController;
  final void Function(String category) onCategoryChanged;
  final void Function(String query) onSearchChanged;
  final void Function(MenuItemModel menu) onAddMenu;
  final VoidCallback onOpenMobileCart;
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

  const PosScreen({
    super.key,
    required this.menus,
    required this.cart,
    required this.selectedCategory,
    required this.searchQuery,
    required this.note,
    required this.paymentMethod,
    required this.cashReceived,
    required this.qrisConfirmed,
    required this.notifPermissionGranted,
    this.matchedQrisNotif,
    required this.searchController,
    required this.noteController,
    required this.cashController,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onAddMenu,
    required this.onOpenMobileCart,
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

  List<MenuItemModel> get _filteredMenus {
    final q = searchQuery.trim().toLowerCase();
    return sortMenusByCategory(menus.where((m) {
      final matchCat = selectedCategory == 'Semua' || m.category == selectedCategory;
      final matchSearch = q.isEmpty || m.name.toLowerCase().contains(q);
      return matchCat && matchSearch;
    }));
  }

  int get _cartTotal => cart.fold(0, (sum, item) => sum + item.subtotal);
  int get _cartQty => cart.fold(0, (sum, item) => sum + item.qty);

  int _qtyForMenu(String menuId) {
    for (final item in cart) {
      if (item.menuId == menuId) return item.qty;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        final menuArea = _buildMenuArea();

        if (isWide) {
          final cartWidth = (constraints.maxWidth * 0.36).clamp(320.0, 400.0);
          return Row(
            children: [
              Expanded(child: menuArea),
              const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
              SizedBox(
                width: cartWidth,
                child: CartPanel(
                  cart: cart,
                  note: note,
                  paymentMethod: paymentMethod,
                  cashReceived: cashReceived,
                  qrisConfirmed: qrisConfirmed,
                  notifPermissionGranted: notifPermissionGranted,
                  matchedQrisNotif: matchedQrisNotif,
                  noteController: noteController,
                  cashController: cashController,
                  onClearCart: onClearCart,
                  onUpdateQty: onUpdateQty,
                  onRemoveItem: onRemoveItem,
                  onNoteChanged: onNoteChanged,
                  onPaymentMethodChanged: onPaymentMethodChanged,
                  onCashChanged: onCashChanged,
                  onClearCash: onClearCash,
                  onQrisConfirmedChanged: onQrisConfirmedChanged,
                  onOpenQrisSetup: onOpenQrisSetup,
                  onOpenQrisDisplay: onOpenQrisDisplay,
                  onCheckout: onCheckout,
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            Expanded(child: menuArea),
            _buildMobileCartBar(),
          ],
        );
      },
    );
  }

  Widget _buildMenuArea() {
    final filtered = _filteredMenus;
    const categories = ['Semua', ...kMenuCategories];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 42,
                child: TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Cari menu...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              searchController.clear();
                              onSearchChanged('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  ),
                  onChanged: onSearchChanged,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final cat = categories[i];
                    final active = selectedCategory == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: active,
                      onSelected: (_) => onCategoryChanged(cat),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: active ? Colors.white : AppColors.textSecondary,
                      ),
                      selectedColor: AppColors.jeilBlue,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: active ? AppColors.jeilBlue : AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded, size: 38, color: AppColors.textMuted),
                        SizedBox(height: 6),
                        Text(
                          'Menu tidak ditemukan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Coba kata kunci lain atau pilih kategori Semua.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    mainAxisExtent: 104,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final menu = filtered[index];
                    return _MenuGridCard(
                      menu: menu,
                      qtyInCart: _qtyForMenu(menu.id),
                      onAdd: () => onAddMenu(menu),
                      onRemove: () => onUpdateQty(menu.id, -1),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMobileCartBar() {
    final total = _cartTotal;
    final qty = _cartQty;
    final empty = qty == 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Material(
        color: AppColors.jeilBlue,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onOpenMobileCart,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: empty ? AppColors.blue800 : AppColors.jeilOrange,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$qty',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        empty ? 'Keranjang kosong' : 'Total pesanan',
                        style: const TextStyle(
                          color: Color(0xFFBFDBFE),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        CurrencyUtils.formatRupiah(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.jeilOrange,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shopping_cart_checkout_rounded, size: 16, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'Bayar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuGridCard extends StatelessWidget {
  final MenuItemModel menu;
  final int qtyInCart;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _MenuGridCard({
    required this.menu,
    required this.qtyInCart,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final inCart = qtyInCart > 0;
    return Material(
      color: inCart ? AppColors.orange50 : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 9, 8, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: inCart ? AppColors.jeilOrange : AppColors.border,
              width: inCart ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppCategoryStyle.bgColor(menu.category),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      AppCategoryStyle.icon(menu.category),
                      size: 17,
                      color: AppCategoryStyle.fgColor(menu.category),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          menu.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          menu.category,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyUtils.formatRupiah(menu.price),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.jeilBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (inCart)
                    _QtyStepper(
                      qty: qtyInCart,
                      menuName: menu.name,
                      onAdd: onAdd,
                      onRemove: onRemove,
                    )
                  else
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.blue50,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.add_rounded, size: 19, color: AppColors.blue600),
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

class _QtyStepper extends StatelessWidget {
  final int qty;
  final String menuName;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _QtyStepper({
    required this.qty,
    required this.menuName,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.jeilOrange),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            tooltip: 'Kurangi $menuName',
            onTap: onRemove,
            background: Colors.white,
            foreground: AppColors.orange700,
            radius: const BorderRadius.horizontal(left: Radius.circular(9)),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: 'Tambah $menuName',
            onTap: onAdd,
            background: AppColors.jeilOrange,
            foreground: Colors.white,
            radius: const BorderRadius.horizontal(right: Radius.circular(9)),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color background;
  final Color foreground;
  final BorderRadius radius;

  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.background,
    required this.foreground,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(icon, size: 18, color: foreground),
          ),
        ),
      ),
    );
  }
}
