import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store.dart';
import '../state/app_state.dart';

/// Dedicated mode for reordering one store's categories — collapsed headers
/// only, so drags are unambiguous (item drags stay on the home screen).
class ReorderCategoriesScreen extends StatelessWidget {
  final Store store;
  const ReorderCategoriesScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: Text('Reorder — ${store.name}')),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.all(12),
        buildDefaultDragHandles: false,
        itemCount: store.categories.length,
        onReorderItem: (o, n) => app.reorderCategories(store, o, n),
        itemBuilder: (_, i) {
          final cat = store.categories[i];
          return Card(
            key: ValueKey('cat-${cat.id}'),
            child: ListTile(
              leading: Text(cat.emoji, style: const TextStyle(fontSize: 21)),
              title: Text(cat.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${cat.items.length} item${cat.items.length == 1 ? '' : 's'}'),
              trailing: ReorderableDragStartListener(
                index: i,
                child: const Icon(Icons.drag_indicator),
              ),
            ),
          );
        },
      ),
    );
  }
}
