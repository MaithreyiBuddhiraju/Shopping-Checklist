import 'item.dart';

class Category {
  final int id;
  int storeId;
  String name;
  String emoji;
  int sortOrder;
  bool collapsed;
  final List<Item> items;

  Category({
    required this.id,
    required this.storeId,
    required this.name,
    this.emoji = '📦',
    required this.sortOrder,
    this.collapsed = false,
    List<Item>? items,
  }) : items = items ?? [];

  int get checkedCount => items.where((i) => i.checked).length;
  bool get allChecked => items.isNotEmpty && checkedCount == items.length;

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int,
        storeId: m['store_id'] as int,
        name: m['name'] as String,
        emoji: m['emoji'] as String,
        sortOrder: m['sort_order'] as int,
        collapsed: (m['collapsed'] as int) != 0,
      );
}
