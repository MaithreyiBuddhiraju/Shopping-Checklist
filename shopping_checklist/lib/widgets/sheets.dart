import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/item.dart';
import '../models/store.dart';
import '../screens/move_items_screen.dart';
import '../state/app_state.dart';

/// Add a new item ([item] == null) or edit an existing one, via a
/// lightweight bottom sheet: name and quantity stepper.
Future<void> showItemSheet(BuildContext context, Category category,
    {Item? item}) {
  final app = context.read<AppState>();
  final nameCtl = TextEditingController(text: item?.name ?? '');
  var quantity = item?.quantity ?? 1;
  var target = category;
  final siblings = item == null
      ? <Category>[]
      : app.stores
          .firstWhere((s) => s.id == category.storeId)
          .categories;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        void submit() {
          final name = nameCtl.text.trim();
          if (name.isEmpty) return;
          if (item == null) {
            app.addItem(category, name, quantity);
          } else {
            // Chain so the edit's write finishes before the move's.
            app.editItem(item, name, quantity).then((_) {
              if (!identical(target, category)) app.moveItems([item], target);
            });
          }
          Navigator.pop(ctx);
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item == null
                    ? 'Add item — ${category.emoji} ${category.name}'
                    : 'Edit item',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Item name',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Spacer(),
                  Text('Qty', style: Theme.of(ctx).textTheme.labelLarge),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: quantity > 1
                        ? () => setSheetState(() => quantity--)
                        : null,
                  ),
                  Text('$quantity',
                      style: Theme.of(ctx).textTheme.titleMedium),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setSheetState(() => quantity++),
                  ),
                ],
              ),
              if (siblings.length > 1) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<Category>(
                  initialValue: target,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final c in siblings)
                      DropdownMenuItem(
                          value: c, child: Text('${c.emoji} ${c.name}')),
                  ],
                  onChanged: (c) =>
                      setSheetState(() => target = c ?? category),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: submit,
                child: Text(item == null ? 'Add' : 'Save'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Add a new category to [store] ([category] == null) or edit an existing one.
Future<void> showCategorySheet(BuildContext context,
    {Store? store, Category? category}) {
  final app = context.read<AppState>();
  final nameCtl = TextEditingController(text: category?.name ?? '');
  final emojiCtl = TextEditingController(text: category?.emoji ?? '');

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      void submit() {
        final name = nameCtl.text.trim();
        if (name.isEmpty) return;
        final emoji = emojiCtl.text.trim().isEmpty ? '📦' : emojiCtl.text.trim();
        if (category == null) {
          app.addCategory(store!, name, emoji);
        } else {
          app.editCategory(category, name, emoji);
        }
        Navigator.pop(ctx);
      }

      return Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(category == null ? 'Add category' : 'Edit category',
                style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  width: 76,
                  child: TextField(
                    controller: emojiCtl,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      labelText: 'Emoji',
                      hintText: '📦',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: nameCtl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Category name',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => submit(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: submit,
              child: Text(category == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      );
    },
  );
}

/// Direct-edit dialog for an item's quantity.
Future<void> showQuantityDialog(BuildContext context, Item item) {
  final app = context.read<AppState>();
  final ctl = TextEditingController(text: '${item.quantity}');

  return showDialog(
    context: context,
    builder: (ctx) {
      void submit() {
        final value = int.tryParse(ctl.text.trim());
        if (value != null && value >= 1) {
          app.setQuantity(item, value);
        }
        Navigator.pop(ctx);
      }

      return AlertDialog(
        title: Text('Quantity — ${item.name}'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onSubmitted: (_) => submit(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: submit, child: const Text('Save')),
        ],
      );
    },
  );
}

/// Long-press actions for a category header: edit or delete.
Future<void> showCategoryActions(BuildContext context, Category category) {
  final app = context.read<AppState>();

  return showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit category'),
            onTap: () {
              Navigator.pop(ctx);
              showCategorySheet(context, category: category);
            },
          ),
          if (category.items.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.drive_file_move_outlined),
              title: const Text('Move items…'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => MoveItemsScreen(category: category)),
                );
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text('Delete category',
                style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(ctx);
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dctx) => AlertDialog(
                  title: Text('Delete "${category.name}"?'),
                  content: Text(category.items.isEmpty
                      ? 'This category is empty.'
                      : 'This deletes the category and its '
                          '${category.items.length} item'
                          '${category.items.length == 1 ? '' : 's'}.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dctx, false),
                        child: const Text('Cancel')),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(dctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                app.deleteCategory(category);
              }
            },
          ),
        ],
      ),
    ),
  );
}

/// Add a store ([store] == null) or rename an existing one.
Future<void> showStoreDialog(BuildContext context, {Store? store}) {
  final app = context.read<AppState>();
  final ctl = TextEditingController(text: store?.name ?? '');

  return showDialog(
    context: context,
    builder: (ctx) {
      void submit() {
        final name = ctl.text.trim();
        if (name.isEmpty) return;
        if (store == null) {
          app.addStore(name);
        } else {
          app.renameStore(store, name);
        }
        Navigator.pop(ctx);
      }

      return AlertDialog(
        title: Text(store == null ? 'Add store' : 'Rename store'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: "e.g. Costco",
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => submit(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: submit, child: Text(store == null ? 'Add' : 'Save')),
        ],
      );
    },
  );
}

/// Long-press actions for a store tab: rename or delete.
Future<void> showStoreActions(BuildContext context, Store store) {
  return showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Rename store'),
            onTap: () {
              Navigator.pop(ctx);
              showStoreDialog(context, store: store);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text('Delete store',
                style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(ctx);
              confirmDeleteStore(context, store);
            },
          ),
        ],
      ),
    ),
  );
}

/// Confirms, then deletes [store] with its categories and items.
Future<void> confirmDeleteStore(BuildContext context, Store store) async {
  final app = context.read<AppState>();
  final n = store.totalItems;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dctx) => AlertDialog(
      title: Text('Delete "${store.name}"?'),
      content: Text('This deletes the store, its '
          '${store.categories.length} categor'
          '${store.categories.length == 1 ? 'y' : 'ies'} and '
          '$n item${n == 1 ? '' : 's'}.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(dctx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed == true) app.deleteStore(store);
}
