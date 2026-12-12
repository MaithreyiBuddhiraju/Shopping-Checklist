import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/sheets.dart';

/// Rename, delete, or drag stores into the order their tabs should appear.
class ReorderStoresScreen extends StatelessWidget {
  const ReorderStoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Manage stores')),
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
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Rename',
                    onPressed: () => showStoreDialog(context, store: store),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    tooltip: 'Delete',
                    onPressed: () => confirmDeleteStore(context, store),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: const Icon(Icons.drag_indicator),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
