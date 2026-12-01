import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../models/food_lot.dart';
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
