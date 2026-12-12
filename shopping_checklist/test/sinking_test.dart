import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_checklist/models/category.dart';
import 'package:shopping_checklist/models/item.dart';

Item _i(int id, String n, {bool checked = false}) =>
    Item(id: id, categoryId: 1, name: n, checked: checked, sortOrder: id);

Category _cat(List<Item> items) =>
    Category(id: 1, storeId: 1, name: 'C', sortOrder: 0, items: items);

List<String> _names(Category c) => c.items.map((i) => i.name).toList();

void main() {
  test('sinkChecked is a stable partition', () {
    final c = _cat([
      _i(1, 'a', checked: true),
      _i(2, 'b'),
      _i(3, 'c', checked: true),
      _i(4, 'd'),
    ]);
    c.sinkChecked();
    expect(_names(c), ['b', 'd', 'a', 'c']);
    expect(c.uncheckedCount, 2);
  });

  test('insertIndexFor: unchecked ends its group, checked goes last', () {
    final c = _cat([_i(1, 'a'), _i(2, 'b'), _i(3, 'x', checked: true)]);
    expect(c.insertIndexFor(false), 2);
    expect(c.insertIndexFor(true), 3);
  });

  test('clampIndexFor keeps items inside their section', () {
    final c = _cat([_i(1, 'a'), _i(2, 'b'), _i(3, 'x', checked: true)]);
    expect(c.clampIndexFor(false, 3), 2); // unchecked can't go below checked
    expect(c.clampIndexFor(true, 0), 2); // checked can't go above unchecked
    expect(c.clampIndexFor(false, 1), 1);
    expect(c.clampIndexFor(true, 3), 3);
  });

  test('unchecking returns an item to the unchecked group', () {
    // Mirrors AppState.toggleChecked: remove, flip, re-insert.
    final x = _i(3, 'x', checked: true);
    final c = _cat([_i(1, 'a'), _i(2, 'b'), x, _i(4, 'y', checked: true)]);
    c.items.remove(x);
    x.checked = false;
    c.items.insert(c.insertIndexFor(false), x);
    expect(_names(c), ['a', 'b', 'x', 'y']);
    expect(c.uncheckedCount, 3);
  });
}
