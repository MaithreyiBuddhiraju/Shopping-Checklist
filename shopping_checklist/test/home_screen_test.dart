import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shopping_checklist/models/category.dart';
import 'package:shopping_checklist/models/item.dart';
import 'package:shopping_checklist/models/store.dart';
import 'package:shopping_checklist/screens/home_screen.dart';
import 'package:shopping_checklist/state/app_state.dart';
import 'package:shopping_checklist/theme.dart';

AppState _state() {
  final app = AppState()..loaded = true;
  app.stores = [
    Store(id: 1, name: 'Wegmans', sortOrder: 0, categories: [
      Category(id: 1, storeId: 1, name: 'Produce', sortOrder: 0, items: [
        Item(id: 1, categoryId: 1, name: 'Apples', sortOrder: 0),
      ]),
    ]),
    Store(id: 2, name: 'Walmart', sortOrder: 1),
  ];
  return app;
}

Future<void> _pump(WidgetTester t, AppState app) => t.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(theme: buildTheme(), home: const HomeScreen()),
      ),
    );

void main() {
  testWidgets('swiping moves between store tabs', (t) async {
    await _pump(t, _state());
    expect(find.text('Apples'), findsOneWidget);
    expect(find.text('No categories yet — tap + to add one'), findsNothing);

    await t.fling(find.text('Produce'), const Offset(-400, 0), 1000);
    await t.pumpAndSettle();
    expect(find.text('Apples'), findsNothing);
    expect(find.text('No categories yet — tap + to add one'), findsOneWidget);
  });

  testWidgets('adding then deleting stores keeps tabs consistent', (t) async {
    final app = _state();
    await _pump(t, app);

    app.stores.add(Store(id: 3, name: 'Costco', sortOrder: 2));
    app.notifyListeners();
    await t.pumpAndSettle();
    expect(find.text('Costco'), findsOneWidget); // new tab, now selected

    app.stores.removeRange(1, 3);
    app.notifyListeners();
    await t.pumpAndSettle();
    expect(find.text('Apples'), findsOneWidget);

    app.stores.clear();
    app.notifyListeners();
    await t.pumpAndSettle();
    expect(find.textContaining('No stores yet'), findsOneWidget);
  });

  testWidgets('long-pressing a store tab opens rename/delete', (t) async {
    await _pump(t, _state());
    await t.longPress(find.text('Walmart'));
    await t.pumpAndSettle();
    expect(find.text('Rename store'), findsOneWidget);
    expect(find.text('Delete store'), findsOneWidget);
  });

  testWidgets('Manage stores screen offers delete per store', (t) async {
    await _pump(t, _state());
    await t.tap(find.byIcon(Icons.more_vert));
    await t.pumpAndSettle();
    await t.tap(find.text('Manage stores'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Delete'), findsNWidgets(2));
    await t.tap(find.byTooltip('Delete').last);
    await t.pumpAndSettle();
    expect(find.text('Delete "Walmart"?'), findsOneWidget);
  });
}
