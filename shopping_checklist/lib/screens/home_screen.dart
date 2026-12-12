import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_card.dart';
import '../widgets/sheets.dart';
import '../models/store.dart';
import 'import_screen.dart';
import 'reorder_categories_screen.dart';
import 'reorder_stores_screen.dart';

enum _MenuAction { importList, saveList, restoreList, uncheckAll, clearAll, reorderCategories, reorderStores }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  TabController? _tabs;
  int _storeCount = 0;

  @override
  void dispose() {
    _tabs?.dispose();
    super.dispose();
  }

  /// Keeps the TabController in step with the number of stores. A store
  /// added lands you on its new tab; a deletion clamps the selection.
  void _syncTabs(int count) {
    if (count == _storeCount && _tabs != null) return;
    final previous = _tabs?.index ?? 0;
    final index = count > _storeCount && _tabs != null
        ? count - 1
        : previous.clamp(0, count == 0 ? 0 : count - 1);
    _tabs?.dispose();
    _storeCount = count;
    _tabs = TabController(length: count, vsync: this, initialIndex: index)
      ..addListener(() {
        if (!_tabs!.indexIsChanging) setState(() {});
      });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    if (!app.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    _syncTabs(app.stores.length);
    final tabs = _tabs!;
    final hasStores = app.stores.isNotEmpty;
    final Store? current = hasStores ? app.stores[tabs.index] : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Checklist',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (current != null)
            IconButton(
              icon: Icon(
                  current.allCollapsed ? Icons.unfold_more : Icons.unfold_less),
              tooltip: current.allCollapsed ? 'Expand all' : 'Collapse all',
              onPressed: current.categories.isEmpty
                  ? null
                  : () => app.toggleCollapseAll(current),
            ),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) => _onMenu(context, action, current),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _MenuAction.importList,
                child: ListTile(
                    leading: Icon(Icons.playlist_add),
                    title: Text('Import list')),
              ),
              const PopupMenuItem(
                value: _MenuAction.saveList,
                child: ListTile(
                    leading: Icon(Icons.bookmark_add_outlined),
                    title: Text('Save list')),
              ),
              const PopupMenuItem(
                value: _MenuAction.restoreList,
                child: ListTile(
                    leading: Icon(Icons.restore),
                    title: Text('Restore saved list')),
              ),
              const PopupMenuItem(
                value: _MenuAction.clearAll,
                child: ListTile(
                    leading: Icon(Icons.delete_sweep_outlined),
                    title: Text('Reset (remove all items)')),
              ),
              const PopupMenuItem(
                value: _MenuAction.uncheckAll,
                child: ListTile(
                    leading: Icon(Icons.check_box_outline_blank),
                    title: Text('Uncheck all')),
              ),
              if (current != null)
                const PopupMenuItem(
                  value: _MenuAction.reorderCategories,
                  child: ListTile(
                      leading: Icon(Icons.swap_vert),
                      title: Text('Reorder categories')),
                ),
              const PopupMenuItem(
                value: _MenuAction.reorderStores,
                child: ListTile(
                    leading: Icon(Icons.storefront_outlined),
                    title: Text('Manage stores')),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(hasStores ? 96 : 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: hasStores
                        ? TabBar(
                            controller: tabs,
                            isScrollable: true,
                            tabAlignment: TabAlignment.start,
                            labelColor: Colors.white,
                            unselectedLabelColor: Colors.white60,
                            indicatorColor: AppColors.orange,
                            dividerColor: Colors.transparent,
                            tabs: [
                              for (final st in app.stores)
                                Tab(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onLongPress: () =>
                                        showStoreActions(context, st),
                                    child: Text(st.name),
                                  ),
                                ),
                            ],
                          )
                        : const SizedBox(height: 48),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_business_outlined),
                    tooltip: 'Add store',
                    onPressed: () => showStoreDialog(context),
                  ),
                ],
              ),
              if (current != null) _ProgressHeader(store: current),
            ],
          ),
        ),
      ),
      body: !hasStores
          ? const Center(
              child: Text('No stores yet — tap the store icon above to add one',
                  style: TextStyle(color: AppColors.mutedText)))
          : TabBarView(
              controller: tabs,
              children: [
                for (final st in app.stores)
                  _StorePage(key: ValueKey('store-page-${st.id}'), store: st),
              ],
            ),
      floatingActionButton: current == null
          ? null
          : FloatingActionButton(
              onPressed: () => showCategorySheet(context, store: current),
              tooltip: 'Add category',
              child: const Icon(Icons.add),
            ),
    );
  }

  Future<void> _onMenu(
      BuildContext context, _MenuAction action, Store? current) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);

    switch (action) {
      case _MenuAction.importList:
        if (context.mounted) {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ImportScreen()));
        }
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
          body: 'Removes ALL items in every store and starts fresh. Stores and '
              'categories are kept. '
              'This can\'t be undone (restore a saved list to get items back).',
          confirmLabel: 'Remove all',
          destructive: true,
        );
        if (ok) await app.clearAllItems();
      case _MenuAction.uncheckAll:
        await app.uncheckAll();
      case _MenuAction.reorderCategories:
        if (context.mounted && current != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ReorderCategoriesScreen(store: current)),
          );
        }
      case _MenuAction.reorderStores:
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReorderStoresScreen()),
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

/// "X of Y checked off" + live progress bar for the active store.
class _ProgressHeader extends StatelessWidget {
  final Store store;
  const _ProgressHeader({required this.store});

  @override
  Widget build(BuildContext context) {
    final allDone = store.totalItems > 0 && store.checkedItems == store.totalItems;
    final pct =
        store.totalItems == 0 ? 0 : (store.progress * 100).round();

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
                    : '${store.checkedItems} of ${store.totalItems} items checked off',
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
              value: store.progress,
              minHeight: 6,
              backgroundColor: Colors.white24,
            ),
          ),
        ],
      ),
    );
  }
}

/// One store's page: its categories as collapsible cards.
class _StorePage extends StatelessWidget {
  final Store store;
  const _StorePage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    if (store.categories.isEmpty) {
      return const Center(
          child: Text('No categories yet — tap + to add one',
              style: TextStyle(color: AppColors.mutedText)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      itemCount: store.categories.length,
      itemBuilder: (_, i) => CategoryCard(
        key: ValueKey('category-${store.categories[i].id}'),
        category: store.categories[i],
      ),
    );
  }
}
