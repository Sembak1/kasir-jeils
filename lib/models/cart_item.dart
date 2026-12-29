import 'menu_item.dart';

class CartItemModel {
  final String menuId;
  final String name;
  final int price;
  final String category;
  final int qty;

  const CartItemModel({
    required this.menuId,
    required this.name,
    required this.price,
    required this.category,
    required this.qty,
  });

  int get subtotal => price * qty;

  CartItemModel copyWith({int? qty}) {
    return CartItemModel(
      menuId: menuId,
      name: name,
      price: price,
      category: category,
      qty: qty ?? this.qty,
    );
  }

  factory CartItemModel.fromMenu(MenuItemModel menu, {int qty = 1}) {
    return CartItemModel(
      menuId: menu.id,
      name: menu.name,
      price: menu.price,
      category: menu.category,
      qty: qty,
    );
  }
}
