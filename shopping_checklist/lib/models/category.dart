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
  /// Items are kept as [unchecked..., checked...]: checked items sink.
  int get uncheckedCount => items.where((i) => !i.checked).length;

  /// Where an item with [checked] state belongs when added to / re-inserted
  /// into [items] (which must not contain it): end of its section.
  int insertIndexFor(bool checked) => checked ? items.length : uncheckedCount;

  /// Clamps a desired index (in [items] after removing the item) into the
  /// section the item belongs to.
  int clampIndexFor(bool checked, int index) {
    final u = uncheckedCount;
    return checked ? index.clamp(u, items.length) : index.clamp(0, u);
  }

  /// Stable partition: unchecked first, checked last.
  void sinkChecked() {
    final unchecked = items.where((i) => !i.checked).toList();
    final checked = items.where((i) => i.checked).toList();
    items
      ..clear()
      ..addAll(unchecked)
      ..addAll(checked);
  }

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
