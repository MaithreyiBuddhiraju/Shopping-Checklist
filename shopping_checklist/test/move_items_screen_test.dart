import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shopping_checklist/models/category.dart';
import 'package:shopping_checklist/models/item.dart';
import 'package:shopping_checklist/models/store.dart';
import 'package:shopping_checklist/screens/move_items_screen.dart';
import 'package:shopping_checklist/state/app_state.dart';

void main() {
  testWidgets('select items, then choose a destination in the same store',
      (t) async {
    final items = Category(id: 1, storeId: 1, name: 'Items', sortOrder: 0, items: [
      Item(id: 1, categoryId: 1, name: 'Apples', sortOrder: 0),
      Item(id: 2, categoryId: 1, name: 'Milk', sortOrder: 1),
    ]);
    final produce =
        Category(id: 2, storeId: 1, name: 'Produce', emoji: '🥬', sortOrder: 1);
    final app = AppState()..loaded = true;
    app.stores = [
      Store(id: 1, name: 'Wegmans', sortOrder: 0, categories: [items, produce]),
      Store(id: 2, name: 'Walmart', sortOrder: 1, categories: [
        Category(id: 3, storeId: 2, name: 'Other store cat', sortOrder: 0),
      ]),
    ];

    await t.pumpWidget(ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(home: MoveItemsScreen(category: items))));

    expect(find.text('Select items to move'), findsOneWidget);
    await t.tap(find.text('Apples'));
    await t.pump();
    expect(find.text('Move 1 to…'), findsOneWidget);

    await t.tap(find.text('Select all'));
    await t.pump();
    expect(find.text('Move 2 to…'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);

    await t.tap(find.text('Move 2 to…'));
    await t.pumpAndSettle();
    expect(find.text('Produce'), findsOneWidget);
    expect(find.text('New category…'), findsOneWidget);
    expect(find.text('Other store cat'), findsNothing); // same store only
  });
}
