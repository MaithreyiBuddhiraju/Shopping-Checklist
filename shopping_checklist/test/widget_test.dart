import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_checklist/models/category.dart';
import 'package:shopping_checklist/models/item.dart';

void main() {
  test('Category checked counts', () {
    final cat = Category(id: 1, name: 'Produce', sortOrder: 0, items: [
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
}
