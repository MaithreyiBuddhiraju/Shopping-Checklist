import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/item.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Tick several items in one category, then move them to another category
/// of the same store. Stays open after a move so you can sort in batches.
class MoveItemsScreen extends StatefulWidget {
  final Category category;
  const MoveItemsScreen({super.key, required this.category});

  @override
  State<MoveItemsScreen> createState() => _MoveItemsScreenState();
}

class _MoveItemsScreenState extends State<MoveItemsScreen> {
  final Set<int> _selected = {};

  List<Item> get _items => widget.category.items;
  List<Item> get _picked =>
      _items.where((i) => _selected.contains(i.id)).toList();

  void _toggleAll() => setState(() {
        if (_selected.length == _items.length) {
          _selected.clear();
        } else {
          _selected.addAll(_items.map((i) => i.id));
        }
      });

  Future<void> _move() async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final store = app.stores.firstWhere((s) => s.id == widget.category.storeId);

    final target = await showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('Move to…',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            for (final c in store.categories)
              if (c.id != widget.category.id)
                ListTile(
                  leading:
                      Text(c.emoji, style: const TextStyle(fontSize: 21)),
                  title: Text(c.name),
                  trailing: Text('${c.items.length}'),
                  onTap: () => Navigator.pop(ctx, c),
                ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('New category…'),
              onTap: () async {
                final created = await _askNewCategory(ctx, app, store);
                if (ctx.mounted && created != null) Navigator.pop(ctx, created);
              },
            ),
          ],
        ),
      ),
    );
    if (target == null) return;

    final moving = _picked;
    await app.moveItems(moving, target);
    if (!mounted) return;
    setState(_selected.clear);
    messenger.showSnackBar(SnackBar(
        content: Text('Moved ${moving.length} to ${target.emoji} ${target.name}')));
    if (_items.isEmpty) nav.pop();
  }

  Future<Category?> _askNewCategory(
      BuildContext ctx, AppState app, store) async {
    final nameCtl = TextEditingController();
    final emojiCtl = TextEditingController();
    return showDialog<Category>(
      context: ctx,
      builder: (dctx) {
        Future<void> submit() async {
          final name = nameCtl.text.trim();
          if (name.isEmpty) return;
          final emoji =
              emojiCtl.text.trim().isEmpty ? '📦' : emojiCtl.text.trim();
          final cat = await app.addCategory(store, name, emoji);
          if (dctx.mounted) Navigator.pop(dctx, cat);
        }

        return AlertDialog(
          title: const Text('New category'),
          content: Row(
            children: [
              SizedBox(
                width: 64,
                child: TextField(
                  controller: emojiCtl,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                      hintText: '📦', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: nameCtl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      hintText: 'Name', border: OutlineInputBorder()),
                  onSubmitted: (_) => submit(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dctx),
                child: const Text('Cancel')),
            FilledButton(onPressed: submit, child: const Text('Create')),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final cat = widget.category;
    final allSelected = _items.isNotEmpty && _selected.length == _items.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Move from ${cat.emoji} ${cat.name}'),
        actions: [
          TextButton(
            onPressed: _items.isEmpty ? null : _toggleAll,
            child: Text(allSelected ? 'None' : 'Select all',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: _items.isEmpty
          ? const Center(
              child: Text('No items left in this category',
                  style: TextStyle(color: AppColors.mutedText)))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final item = _items[i];
                return CheckboxListTile(
                  key: ValueKey('move-${item.id}'),
                  value: _selected.contains(item.id),
                  onChanged: (v) => setState(() {
                    v == true
                        ? _selected.add(item.id)
                        : _selected.remove(item.id);
                  }),
                  title: Text(item.name),
                  subtitle: item.quantity > 1 ? Text('Qty ${item.quantity}') : null,
                  controlAffinity: ListTileControlAffinity.leading,
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _selected.isEmpty ? null : _move,
            child: Text(_selected.isEmpty
                ? 'Select items to move'
                : 'Move ${_selected.length} to…'),
          ),
        ),
      ),
    );
  }
}
