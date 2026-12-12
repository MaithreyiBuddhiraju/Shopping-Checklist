import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

/// Drag stores into the order their tabs should appear.
class ReorderStoresScreen extends StatelessWidget {
  const ReorderStoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Reorder stores')),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.all(12),
        buildDefaultDragHandles: false,
        itemCount: app.stores.length,
        onReorderItem: app.reorderStores,
        itemBuilder: (_, i) {
          final store = app.stores[i];
          return Card(
            key: ValueKey('store-${store.id}'),
            child: ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(store.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${store.totalItems} items'),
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
