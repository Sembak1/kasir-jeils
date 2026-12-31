class MenuItemModel {
  final String id;
  final String name;
  final int price;
  final String category;

  const MenuItemModel({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
  });

  MenuItemModel copyWith({
    String? id,
    String? name,
    int? price,
    String? category,
  }) {
    return MenuItemModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category ?? this.category,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'category': category,
      };

  factory MenuItemModel.fromMap(Map<String, Object?> map) {
    return MenuItemModel(
      id: map['id'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toInt(),
      category: map['category'] as String,
    );
  }
}

const List<String> kMenuCategories = ['Soto', 'Minuman', 'Tambahan'];

int menuCategoryOrder(String category) {
  final index = kMenuCategories.indexOf(category);
  return index == -1 ? kMenuCategories.length : index;
}

/// Urutkan Soto, lalu Minuman, lalu Tambahan. Dalam satu kategori urutan
/// asli (urutan simpan) tetap dipertahankan.
List<MenuItemModel> sortMenusByCategory(Iterable<MenuItemModel> menus) {
  final list = menus.toList();
  final originalIndex = {for (var i = 0; i < list.length; i++) list[i].id: i};
  list.sort((a, b) {
    final byCategory = menuCategoryOrder(a.category).compareTo(menuCategoryOrder(b.category));
    if (byCategory != 0) return byCategory;
    return originalIndex[a.id]!.compareTo(originalIndex[b.id]!);
  });
  return list;
}

const List<MenuItemModel> kDefaultMenus = [
  MenuItemModel(id: 's1', name: 'Soto Ayam Lamongan', price: 15000, category: 'Soto'),
  MenuItemModel(id: 's2', name: 'Soto Daging Sapi', price: 22000, category: 'Soto'),
  MenuItemModel(id: 's3', name: 'Soto Campur Spesial', price: 20000, category: 'Soto'),
  MenuItemModel(id: 't1', name: 'Nasi Putih', price: 5000, category: 'Tambahan'),
  MenuItemModel(id: 't2', name: 'Sate Telur Puyuh', price: 4000, category: 'Tambahan'),
  MenuItemModel(id: 't3', name: 'Sate Usus / Ati Ampela', price: 4000, category: 'Tambahan'),
  MenuItemModel(id: 't4', name: 'Tempe Goreng / Mendoan', price: 3000, category: 'Tambahan'),
  MenuItemModel(id: 't5', name: 'Kerupuk Puli / Udang', price: 2000, category: 'Tambahan'),
  MenuItemModel(id: 'd1', name: 'Es Teh Manis', price: 5000, category: 'Minuman'),
  MenuItemModel(id: 'd2', name: 'Es Jeruk Peras', price: 7000, category: 'Minuman'),
  MenuItemModel(id: 'd3', name: 'Teh Hangat', price: 4000, category: 'Minuman'),
];
