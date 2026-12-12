import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_card.dart';
import '../widgets/sheets.dart';
import 'reorder_categories_screen.dart';

enum _MenuAction { saveList, restoreList, uncheckAll, clearAll, reorderCategories }

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    if (!app.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Checklist',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: Icon(
                app.allCollapsed ? Icons.unfold_more : Icons.unfold_less),
            tooltip: app.allCollapsed ? 'Expand all' : 'Collapse all',
            onPressed: app.categories.isEmpty
                ? null
                : () => app.toggleCollapseAll(),
          ),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) => _onMenu(context, action),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _MenuAction.saveList,
                child: ListTile(
                    leading: Icon(Icons.bookmark_add_outlined),
                    title: Text('Save list')),
              ),
              PopupMenuItem(
                value: _MenuAction.restoreList,
                child: ListTile(
                    leading: Icon(Icons.restore),
                    title: Text('Restore saved list')),
              ),
              PopupMenuItem(
                value: _MenuAction.clearAll,
                child: ListTile(
                    leading: Icon(Icons.delete_sweep_outlined),
                    title: Text('Reset (remove all items)')),
              ),
              PopupMenuItem(
                value: _MenuAction.uncheckAll,
                child: ListTile(
                    leading: Icon(Icons.check_box_outline_blank),
                    title: Text('Uncheck all')),
              ),
              PopupMenuItem(
                value: _MenuAction.reorderCategories,
                child: ListTile(
                    leading: Icon(Icons.swap_vert),
                    title: Text('Reorder categories')),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: _ProgressHeader(app: app),
        ),
      ),
      body: app.categories.isEmpty
          ? const Center(
              child: Text('No categories yet — tap + to add one',
                  style: TextStyle(color: AppColors.mutedText)))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: app.categories.length,
              itemBuilder: (_, i) => CategoryCard(
                key: ValueKey('category-${app.categories[i].id}'),
                category: app.categories[i],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCategorySheet(context),
        tooltip: 'Add category',
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _onMenu(BuildContext context, _MenuAction action) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);

    switch (action) {
      case _MenuAction.saveList:
        final ok = await _confirm(
          context,
          title: 'Save list?',
          body: 'Saves the current categories, items and quantities '
              '(checkmarks are not saved). This replaces the previous save.',
          confirmLabel: 'Save',
        );
        if (ok) {
          await app.saveTemplate();
          messenger.showSnackBar(const SnackBar(content: Text('List saved')));
        }
      case _MenuAction.restoreList:
        final ok = await _confirm(
          context,
          title: 'Restore saved list?',
          body: 'Replaces the current list with your last saved one and '
              'clears all checkmarks.',
          confirmLabel: 'Restore',
          destructive: true,
        );
        if (ok) {
          await app.restoreFromTemplate();
          messenger.showSnackBar(
              const SnackBar(content: Text('Saved list restored')));
        }
      case _MenuAction.clearAll:
        final ok = await _confirm(
          context,
          title: 'Reset list?',
          body: 'Removes ALL items and starts fresh. Categories are kept. '
              'This can\'t be undone (restore a saved list to get items back).',
          confirmLabel: 'Remove all',
          destructive: true,
        );
        if (ok) await app.clearAllItems();
      case _MenuAction.uncheckAll:
        await app.uncheckAll();
      case _MenuAction.reorderCategories:
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const ReorderCategoriesScreen()),
          );
        }
    }
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red)
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }
}

/// "X of Y got" + live progress bar, pinned under the app bar title.
class _ProgressHeader extends StatelessWidget {
  final AppState app;
  const _ProgressHeader({required this.app});

  @override
  Widget build(BuildContext context) {
    final allDone = app.totalItems > 0 && app.checkedItems == app.totalItems;
    final pct =
        app.totalItems == 0 ? 0 : (app.progress * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                allDone
                    ? 'All done! 🎉'
                    : '${app.checkedItems} of ${app.totalItems} items checked off',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                allDone ? '🎉' : '$pct%',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: app.progress,
              minHeight: 6,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }
}
