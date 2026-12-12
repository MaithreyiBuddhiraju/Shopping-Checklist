import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../import/list_parser.dart';
import '../models/category.dart';
import '../models/item.dart';
import '../models/store.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'shopping_checklist.db');
    return openDatabase(
      path,
      version: 1,
      // sqflite ships with foreign keys OFF; cascade deletes depend on this.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE stores (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT    NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE template_stores (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT    NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE categories (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        store_id   INTEGER NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
        name       TEXT    NOT NULL,
        emoji      TEXT    NOT NULL DEFAULT '📦',
        sort_order INTEGER NOT NULL,
        collapsed  INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE items (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
        name        TEXT    NOT NULL,
        quantity    INTEGER NOT NULL DEFAULT 1,
        checked     INTEGER NOT NULL DEFAULT 0,
        sort_order  INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE template_categories (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        store_id   INTEGER NOT NULL REFERENCES template_stores(id) ON DELETE CASCADE,
        name       TEXT    NOT NULL,
        emoji      TEXT    NOT NULL DEFAULT '📦',
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE template_items (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL REFERENCES template_categories(id) ON DELETE CASCADE,
        name        TEXT    NOT NULL,
        quantity    INTEGER NOT NULL DEFAULT 1,
        sort_order  INTEGER NOT NULL
      )
    ''');

    // Starter stores (user can add/rename/delete). Categories start empty.
    const starter = ['Wegmans', 'Indian store', "Trader Joe's", 'Walmart'];
    for (var i = 0; i < starter.length; i++) {
      await db.insert('stores', {'name': starter[i], 'sort_order': i});
    }
  }


  // ── Load ──────────────────────────────────────────────────────────

  Future<List<Store>> loadAll() async {
    final db = await database;
    final storeRows = await db.query('stores', orderBy: 'sort_order');
    final catRows = await db.query('categories', orderBy: 'sort_order');
    final itemRows = await db.query('items', orderBy: 'sort_order');
    final stores = storeRows.map(Store.fromMap).toList();
    final storeById = {for (final s in stores) s.id: s};
    final catById = <int, Category>{};
    for (final row in catRows) {
      final cat = Category.fromMap(row);
      catById[cat.id] = cat;
      storeById[cat.storeId]?.categories.add(cat);
    }
    for (final row in itemRows) {
      final item = Item.fromMap(row);
      catById[item.categoryId]?.items.add(item);
    }
    for (final c in catById.values) {
      c.sinkChecked();
    }
    return stores;
  }

  // ── Stores ────────────────────────────────────────────────────────

  Future<int> insertStore(String name, int sortOrder) async {
    final db = await database;
    return db.insert('stores', {'name': name, 'sort_order': sortOrder});
  }

  Future<void> updateStoreName(int id, String name) async {
    final db = await database;
    await db.update('stores', {'name': name}, where: 'id = ?', whereArgs: [id]);
  }

  /// Categories and items cascade.
  Future<void> deleteStore(int id) async {
    final db = await database;
    await db.delete('stores', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateStoreOrder(List<Store> stores) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < stores.length; i++) {
      batch.update('stores', {'sort_order': i},
          where: 'id = ?', whereArgs: [stores[i].id]);
    }
    await batch.commit(noResult: true);
  }

  // ── Categories ────────────────────────────────────────────────────

  Future<int> insertCategory(
      int storeId, String name, String emoji, int sortOrder) async {
    final db = await database;
    return db.insert('categories', {
      'store_id': storeId,
      'name': name,
      'emoji': emoji,
      'sort_order': sortOrder,
    });
  }

  Future<void> updateCategory(Category c) async {
    final db = await database;
    await db.update(
      'categories',
      {'name': c.name, 'emoji': c.emoji, 'collapsed': c.collapsed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  Future<void> deleteCategory(int id) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setAllCollapsed(int storeId, bool collapsed) async {
    final db = await database;
    await db.update('categories', {'collapsed': collapsed ? 1 : 0},
        where: 'store_id = ?', whereArgs: [storeId]);
  }

  Future<void> updateCategoryOrder(List<Category> cats) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < cats.length; i++) {
      batch.update('categories', {'sort_order': i},
          where: 'id = ?', whereArgs: [cats[i].id]);
    }
    await batch.commit(noResult: true);
  }

  // ── Items ─────────────────────────────────────────────────────────

  /// Inserts [item]; when [keepId] is true the item's existing id is reused
  /// (used by undo-restore so references stay valid).
  Future<int> insertItem(Item item, {bool keepId = false}) async {
    final db = await database;
    final map = item.toMap();
    if (!keepId) map.remove('id');
    return db.insert('items', map);
  }

  Future<void> updateItem(Item item) async {
    final db = await database;
    await db.update('items', item.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> deleteItem(int id) async {
    final db = await database;
    await db.delete('items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateItemOrder(List<Item> items) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < items.length; i++) {
      batch.update('items', {'sort_order': i},
          where: 'id = ?', whereArgs: [items[i].id]);
    }
    await batch.commit(noResult: true);
  }

  /// Removes every item but keeps categories — a fresh list.
  Future<void> clearAllItems() async {
    final db = await database;
    await db.delete('items');
  }

  /// Persists category membership and order for every item in [cats].
  Future<void> persistLayout(List<Category> cats) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final c in cats) {
        for (var i = 0; i < c.items.length; i++) {
          batch.update(
              'items', {'category_id': c.id, 'sort_order': i},
              where: 'id = ?', whereArgs: [c.items[i].id]);
        }
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> uncheckAll() async {
    final db = await database;
    await db.update('items', {'checked': 0});
  }

  // ── Template ──────────────────────────────────────────────────────

  /// Snapshots the active list (stores, categories, items, quantities — not
  /// checked state) into the template tables, replacing any previous save.
  Future<void> saveTemplate() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('template_items');
      await txn.delete('template_categories');
      await txn.delete('template_stores');
      await _copyTree(txn, from: 'stores', to: 'template_stores',
          fromCat: 'categories', toCat: 'template_categories',
          fromItem: 'items', toItem: 'template_items', withChecked: false);
    });
  }

  /// Replaces the active list with the saved snapshot, everything unchecked.
  Future<void> restoreFromTemplate() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('items');
      await txn.delete('categories');
      await txn.delete('stores');
      await _copyTree(txn, from: 'template_stores', to: 'stores',
          fromCat: 'template_categories', toCat: 'categories',
          fromItem: 'template_items', toItem: 'items', withChecked: true);
    });
  }

  Future<void> _copyTree(
    Transaction txn, {
    required String from,
    required String to,
    required String fromCat,
    required String toCat,
    required String fromItem,
    required String toItem,
    required bool withChecked,
  }) async {
    final stores = await txn.query(from, orderBy: 'sort_order');
    for (final st in stores) {
      final storeId = await txn.insert(
          to, {'name': st['name'], 'sort_order': st['sort_order']});
      final cats = await txn.query(fromCat,
          where: 'store_id = ?', whereArgs: [st['id']], orderBy: 'sort_order');
      for (final c in cats) {
        final catId = await txn.insert(toCat, {
          'store_id': storeId,
          'name': c['name'],
          'emoji': c['emoji'],
          'sort_order': c['sort_order'],
        });
        final items = await txn.query(fromItem,
            where: 'category_id = ?', whereArgs: [c['id']], orderBy: 'sort_order');
        for (final it in items) {
          await txn.insert(toItem, {
            'category_id': catId,
            'name': it['name'],
            'quantity': it['quantity'],
            if (withChecked) 'checked': 0,
            'sort_order': it['sort_order'],
          });
        }
      }
    }
  }

  // ── Import ────────────────────────────────────────────────────────

  /// Merges [list] into the active checklist in one transaction. Stores are
  /// matched by [normalizeKey] (created if missing); items go into each
  /// store's [importCategoryName] category (created if missing). Items whose
  /// name already exists anywhere in that store are skipped. Nothing existing
  /// is modified or deleted.
  Future<ImportResult> importList(ParsedList list) async {
    final db = await database;
    var storesCreated = 0, added = 0, skipped = 0;

    await db.transaction((txn) async {
      final storeRows = await txn.query('stores');
      final storeIds = {
        for (final r in storeRows)
          normalizeKey(r['name'] as String): r['id'] as int
      };

      for (final ps in list.stores) {
        final key = normalizeKey(ps.name);
        var storeId = storeIds[key];
        if (storeId == null) {
          storeId = await txn.insert('stores',
              {'name': ps.name, 'sort_order': storeIds.length});
          storeIds[key] = storeId;
          storesCreated++;
        }

        // Existing item names in this store (all categories).
        final existing = <String>{
          for (final r in await txn.rawQuery(
              'SELECT i.name FROM items i JOIN categories c '
              'ON c.id = i.category_id WHERE c.store_id = ?', [storeId]))
            normalizeKey(r['name'] as String)
        };
        final fresh = <ParsedItem>[];
        for (final it in ps.items) {
          if (existing.add(normalizeKey(it.name))) {
            fresh.add(it);
          } else {
            skipped++;
          }
        }
        if (fresh.isEmpty) continue;

        final cats = await txn.query('categories',
            where: 'store_id = ?', whereArgs: [storeId]);
        final match = cats.where(
            (c) => normalizeKey(c['name'] as String) ==
                normalizeKey(importCategoryName));
        final catId = match.isNotEmpty
            ? match.first['id'] as int
            : await txn.insert('categories', {
                'store_id': storeId,
                'name': importCategoryName,
                'emoji': importCategoryEmoji,
                'sort_order': cats.length,
              });
        var order = Sqflite.firstIntValue(await txn.rawQuery(
                'SELECT COUNT(*) FROM items WHERE category_id = ?', [catId])) ??
            0;
        for (final it in fresh) {
          await txn.insert('items', {
            'category_id': catId,
            'name': it.name,
            'quantity': 1,
            'checked': it.checked ? 1 : 0,
            'sort_order': order++,
          });
          added++;
        }
      }
    });

    return ImportResult(
        storesCreated: storesCreated, itemsAdded: added, itemsSkipped: skipped);
  }
}

const importCategoryName = 'Items';
const importCategoryEmoji = '🛒';

class ImportResult {
  final int storesCreated, itemsAdded, itemsSkipped;
  const ImportResult({
    required this.storesCreated,
    required this.itemsAdded,
    required this.itemsSkipped,
  });
}
