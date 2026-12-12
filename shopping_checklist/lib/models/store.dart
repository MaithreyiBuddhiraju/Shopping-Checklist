import 'category.dart';

/// Top level of the hierarchy: Store → Category → Item.
class Store {
  final int id;
  String name;
  int sortOrder;
  final List<Category> categories;

  Store({
    required this.id,
    required this.name,
    required this.sortOrder,
    List<Category>? categories,
  }) : categories = categories ?? [];

  int get totalItems => categories.fold(0, (s, c) => s + c.items.length);
  int get checkedItems => categories.fold(0, (s, c) => s + c.checkedCount);
  double get progress => totalItems == 0 ? 0 : checkedItems / totalItems;
  bool get allCollapsed =>
      categories.isNotEmpty && categories.every((c) => c.collapsed);

  factory Store.fromMap(Map<String, Object?> m) => Store(
        id: m['id'] as int,
        name: m['name'] as String,
        sortOrder: m['sort_order'] as int,
      );
}
