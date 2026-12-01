import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../models/food_lot.dart';
import '../models/shopping_item.dart';
import 'lot_repository.dart';

/// Stockage SQLite commun à Android, au Web et aux tests sur disque.
class SqliteLotRepository implements LotRepository {
  SqliteLotRepository(this._database);

  final AppDatabase _database;

  Future<List<FoodLot>> _read(DatabaseExecutor db) async {
    final rows = await db.query(
      'lots',
      orderBy: 'expiry ASC, name COLLATE NOCASE ASC',
    );
    return rows.map(FoodLot.fromMap).toList();
  }

  @override
  Future<List<FoodLot>> all() => _database.run(_read);

  @override
  Future<List<ShoppingItem>> shoppingItems() => _database.run((db) async {
    final rows = await db.query('shopping_items');
    return [
      for (final row in rows)
        (
          key: row['item_key'] as String,
          name: row['name'] as String,
          bought: row['bought'] == 1,
        ),
    ];
  });

  @override
  Future<void> saveShoppingItem(ShoppingItem item) => _database.run((db) async {
    await db.insert('shopping_items', {
      'item_key': item.key,
      'name': item.name,
      'bought': item.bought ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });

  @override
  Future<void> deleteShoppingItem(String key) => _database.run((db) async {
    await db.delete('shopping_items', where: 'item_key = ?', whereArgs: [key]);
  });

  @override
  Future<void> save(FoodLot lot) => _database.run((db) async {
    await db.insert(
      'lots',
      lot.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  });

  @override
  Future<void> delete(String id) => _database.run((db) async {
    await db.delete('lots', where: 'id = ?', whereArgs: [id]);
  });

  @override
  Future<List<FoodLot>> merge(List<FoodLot> lots) => _database.run((db) async {
    return db.transaction((txn) async {
      for (final lot in lots) {
        final old = await txn.query(
          'lots',
          columns: ['updated_at'],
          where: 'id = ?',
          whereArgs: [lot.id],
        );
        if (old.isEmpty ||
            lot.updatedAt.isAfter(
              DateTime.parse(old.first['updated_at'] as String),
            )) {
          await txn.insert(
            'lots',
            lot.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      return _read(txn);
    });
  });

  @override
  Future<void> close() => _database.close();
}
