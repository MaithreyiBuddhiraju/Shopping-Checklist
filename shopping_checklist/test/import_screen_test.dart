import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shopping_checklist/models/category.dart';
import 'package:shopping_checklist/models/item.dart';
import 'package:shopping_checklist/models/store.dart';
import 'package:shopping_checklist/screens/import_screen.dart';
import 'package:shopping_checklist/state/app_state.dart';

void main() {
  testWidgets('preview marks existing vs new stores and duplicates', (t) async {
    final app = AppState()..loaded = true;
    app.stores = [
      Store(id: 1, name: "Trader Joe's", sortOrder: 0, categories: [
        Category(id: 1, storeId: 1, name: 'Items', sortOrder: 0, items: [
          Item(id: 1, categoryId: 1, name: 'Instant coffee', sortOrder: 0),
        ]),
      ]),
    ];
    await t.pumpWidget(ChangeNotifierProvider.value(
        value: app, child: const MaterialApp(home: ImportScreen())));

    expect(find.text('Nothing to import'), findsOneWidget);

    await t.enterText(
        find.byType(TextField),
        '[ ] ##### Trader Joes\n[ ] Instant coffee\n[ ] Tea\n'
        '[ ] ##### FOR PUJA\n[ ] Flowers\n');
    await t.pump();

    expect(find.text('Trader Joes'), findsOneWidget);
    expect(find.text('existing store · 1 to add · 1 already there'),
        findsOneWidget);
    expect(find.text('For Puja'), findsOneWidget);
    expect(find.text('new store · 1 to add'), findsOneWidget);
    expect(find.text('Import 2 items'), findsOneWidget);
  });
}
