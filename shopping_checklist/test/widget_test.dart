import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_checklist/models/category.dart';
import 'package:shopping_checklist/models/item.dart';
import 'package:shopping_checklist/models/store.dart';

void main() {
  test('Category checked counts', () {
    final cat = Category(id: 1, storeId: 1, name: 'Produce', sortOrder: 0, items: [
      Item(id: 1, categoryId: 1, name: 'Apples', checked: true, sortOrder: 0),
      Item(id: 2, categoryId: 1, name: 'Kale', sortOrder: 1),
    ]);
    expect(cat.checkedCount, 1);
    expect(cat.allChecked, false);
    cat.items[1].checked = true;
    expect(cat.allChecked, true);
  });

  test('Item round-trips through map', () {
    final item =
        Item(id: 7, categoryId: 3, name: 'Milk', quantity: 2, sortOrder: 2);
    final back = Item.fromMap(item.toMap());
    expect(back.name, 'Milk');
    expect(back.quantity, 2);
    expect(back.checked, false);
  });

  test('Store totals roll up across categories', () {
    final store = Store(id: 1, name: 'Wegmans', sortOrder: 0, categories: [
      Category(id: 1, storeId: 1, name: 'Produce', sortOrder: 0, items: [
        Item(id: 1, categoryId: 1, name: 'Apples', checked: true, sortOrder: 0),
      ]),
      Category(id: 2, storeId: 1, name: 'Dairy', sortOrder: 1, items: [
        Item(id: 2, categoryId: 2, name: 'Milk', sortOrder: 0),
        Item(id: 3, categoryId: 2, name: 'Eggs', sortOrder: 1),
      ]),
    ]);
    expect(store.totalItems, 3);
    expect(store.checkedItems, 1);
    expect(store.progress, closeTo(1 / 3, 1e-9));
    expect(store.allCollapsed, false);
  });
}
