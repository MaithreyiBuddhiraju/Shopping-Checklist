import 'package:flutter/foundation.dart' hide Category;

import '../db/database_helper.dart';
import '../import/list_parser.dart';
import '../models/category.dart';
import '../models/item.dart';
import '../models/store.dart';

/// Single source of truth for the checklist. Every mutation persists to
/// SQLite first, then updates the in-memory list and notifies listeners.
class AppState extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<Store> stores = [];
  bool loaded = false;

  /// Flat view across all stores (used for item/category lookups).
  Iterable<Category> get categories => stores.expand((s) => s.categories);

  Future<void> load() async {
    stores = await _db.loadAll();
    loaded = true;
    notifyListeners();
  }

  // ── Items ─────────────────────────────────────────────────────────

  /// Checked items sink to the bottom of their category; unchecking returns
  /// an item to the end of the unchecked group.
  Future<void> toggleChecked(Item item) async {
    item.checked = !item.checked;
    final cat = _categoryOf(item);
    if (cat != null) {
      cat.items.remove(item);
      cat.items.insert(cat.insertIndexFor(item.checked), item);
    }
    await _db.updateItem(item);
    if (cat != null) await _renumberItems(cat);
    notifyListeners();
  }

  Future<void> setQuantity(Item item, int quantity) async {
    if (quantity < 1) return;
    item.quantity = quantity;
    await _db.updateItem(item);
    notifyListeners();
  }

  Future<void> addItem(Category cat, String name, int quantity) async {
    // New items go at the end of the unchecked group, above checked ones.
    final index = cat.uncheckedCount;
    final id = await _db.insertItem(Item(
        id: 0,
        categoryId: cat.id,
        name: name,
        quantity: quantity,
        sortOrder: index));
    cat.items.insert(
        index,
        Item(
            id: id,
            categoryId: cat.id,
            name: name,
            quantity: quantity,
            sortOrder: index));
    await _renumberItems(cat);
    notifyListeners();
  }

  Future<void> editItem(Item item, String name, int quantity) async {
    item.name = name;
    item.quantity = quantity < 1 ? 1 : quantity;
    await _db.updateItem(item);
    notifyListeners();
  }

  Future<void> deleteItem(Item item) async {
    await _db.deleteItem(item.id);
    final cat = _categoryOf(item);
    cat?.items.remove(item);
    // Renumber so sort_order stays gap-free — otherwise a later addItem()
    // (which assigns sortOrder = items.length) can collide with an existing
    // item's sort_order, leaving order unstable across reloads.
    if (cat != null) await _renumberItems(cat);
    notifyListeners();
  }

  /// Undo for [deleteItem]: reinserts the item (same id) at its old position.
  Future<void> restoreItem(Item item) async {
    final cat = _categoryOf(item);
    if (cat == null) return; // category was deleted meanwhile
    await _db.insertItem(item, keepId: true);
    final index = cat.clampIndexFor(
        item.checked, item.sortOrder.clamp(0, cat.items.length));
    cat.items.insert(index, item);
    await _renumberItems(cat);
    notifyListeners();
  }

  // Index parameters follow onReorderItem semantics (newIndex pre-adjusted).
  Future<void> reorderItems(Category cat, int oldIndex, int newIndex) async {
    final item = cat.items.removeAt(oldIndex);
    // Stay inside the item's own section (unchecked vs checked).
    cat.items.insert(cat.clampIndexFor(item.checked, newIndex), item);
    await _renumberItems(cat);
    notifyListeners();
  }

  /// Moves [items] into [target] (any category, normally the same store).
  /// Each lands at the end of its section (checked stay below unchecked).
  Future<void> moveItems(List<Item> items, Category target) async {
    final touched = <Category>{target};
    for (final item in items) {
      final from = _categoryOf(item);
      if (from == null || identical(from, target)) continue;
      from.items.remove(item);
      touched.add(from);
      item.categoryId = target.id;
      target.items.insert(target.insertIndexFor(item.checked), item);
    }
    for (final c in touched) {
      for (var i = 0; i < c.items.length; i++) {
        c.items[i].sortOrder = i;
      }
    }
    await _db.persistLayout(touched.toList());
    notifyListeners();
  }

  Future<void> _renumberItems(Category cat) async {
    for (var i = 0; i < cat.items.length; i++) {
      cat.items[i].sortOrder = i;
    }
    await _db.updateItemOrder(cat.items);
  }

  Category? _categoryOf(Item item) {
    for (final c in categories) {
      if (c.id == item.categoryId) return c;
    }
    return null;
  }

  // ── Stores ────────────────────────────────────────────────────────

  Future<void> addStore(String name) async {
    final id = await _db.insertStore(name, stores.length);
    stores.add(Store(id: id, name: name, sortOrder: stores.length));
    notifyListeners();
  }

  Future<void> renameStore(Store store, String name) async {
    await _db.updateStoreName(store.id, name);
    store.name = name;
    notifyListeners();
  }

  Future<void> deleteStore(Store store) async {
    await _db.deleteStore(store.id); // categories + items cascade
    stores.remove(store);
    for (var i = 0; i < stores.length; i++) {
      stores[i].sortOrder = i;
    }
    await _db.updateStoreOrder(stores);
    notifyListeners();
  }

  Future<void> reorderStores(int oldIndex, int newIndex) async {
    final store = stores.removeAt(oldIndex);
    stores.insert(newIndex, store);
    for (var i = 0; i < stores.length; i++) {
      stores[i].sortOrder = i;
    }
    await _db.updateStoreOrder(stores);
    notifyListeners();
  }

  // ── Categories ────────────────────────────────────────────────────

  Future<Category> addCategory(Store store, String name, String emoji) async {
    final order = store.categories.length;
    final id = await _db.insertCategory(store.id, name, emoji, order);
    final cat = Category(
        id: id, storeId: store.id, name: name, emoji: emoji, sortOrder: order);
    store.categories.add(cat);
    notifyListeners();
    return cat;
  }

  Future<void> editCategory(Category cat, String name, String emoji) async {
    cat.name = name;
    cat.emoji = emoji;
    await _db.updateCategory(cat);
    notifyListeners();
  }

  Future<void> deleteCategory(Category cat) async {
    final store = _storeOf(cat);
    await _db.deleteCategory(cat.id); // items cascade
    if (store == null) return;
    store.categories.remove(cat);
    // Renumber so sort_order stays gap-free — same reasoning as deleteItem.
    for (var i = 0; i < store.categories.length; i++) {
      store.categories[i].sortOrder = i;
    }
    await _db.updateCategoryOrder(store.categories);
    notifyListeners();
  }

  Future<void> toggleCollapsed(Category cat) async {
    cat.collapsed = !cat.collapsed;
    await _db.updateCategory(cat);
    notifyListeners();
  }

  Future<void> toggleCollapseAll(Store store) async {
    final collapse = !store.allCollapsed;
    await _db.setAllCollapsed(store.id, collapse);
    for (final c in store.categories) {
      c.collapsed = collapse;
    }
    notifyListeners();
  }

  Future<void> reorderCategories(Store store, int oldIndex, int newIndex) async {
    final cat = store.categories.removeAt(oldIndex);
    store.categories.insert(newIndex, cat);
    for (var i = 0; i < store.categories.length; i++) {
      store.categories[i].sortOrder = i;
    }
    await _db.updateCategoryOrder(store.categories);
    notifyListeners();
  }

  Store? _storeOf(Category cat) {
    for (final s in stores) {
      if (s.id == cat.storeId) return s;
    }
    return null;
  }

  // ── Bulk / template ───────────────────────────────────────────────

  Future<void> uncheckAll() async {
    await _db.uncheckAll();
    for (final c in categories) {
      for (final i in c.items) {
        i.checked = false;
      }
    }
    notifyListeners();
  }

  /// Merges a parsed list into the checklist (DB first), then reloads.
  Future<ImportResult> importList(ParsedList list) async {
    final result = await _db.importList(list);
    await load();
    return result;
  }

  Future<void> saveTemplate() => _db.saveTemplate();

  Future<void> restoreFromTemplate() async {
    await _db.restoreFromTemplate();
    await load();
  }

  /// Removes all items (categories stay) — start a fresh list.
  Future<void> clearAllItems() async {
    await _db.clearAllItems();
    for (final c in categories) {
      c.items.clear();
    }
    notifyListeners();
  }
}
