class Item {
  final int id;
  int categoryId;
  String name;
  int quantity;
  bool checked;
  int sortOrder;

  Item({
    required this.id,
    required this.categoryId,
    required this.name,
    this.quantity = 1,
    this.checked = false,
    required this.sortOrder,
  });

  factory Item.fromMap(Map<String, Object?> m) => Item(
        id: m['id'] as int,
        categoryId: m['category_id'] as int,
        name: m['name'] as String,
        quantity: m['quantity'] as int,
        checked: (m['checked'] as int) != 0,
        sortOrder: m['sort_order'] as int,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
        'quantity': quantity,
        'checked': checked ? 1 : 0,
        'sort_order': sortOrder,
      };
}
