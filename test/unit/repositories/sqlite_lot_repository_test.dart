import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reserve/core/database/app_database.dart';
import 'package:reserve/features/pantry/models/food_lot.dart';
import 'package:reserve/features/pantry/repositories/sqlite_lot_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/fake_lot_repository.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late String path;
  late SqliteLotRepository repo;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('reserve-test-');
    path = '${dir.path}/lots.db';
    repo = SqliteLotRepository(
      AppDatabase(factory: databaseFactoryFfi, databasePath: path),
    );
  });
  tearDown(() async {
    await repo.close();
    await dir.delete(recursive: true);
  });
  test('une base v1 existante est conservée après la réorganisation', () async {
    // Schéma historique : fixture indépendante du nouveau point d'ouverture.
    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE lots (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              quantity INTEGER NOT NULL CHECK(quantity > 0 AND quantity <= 999999),
              unit TEXT NOT NULL,
              place TEXT NOT NULL,
              status TEXT NOT NULL,
              expiry TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              notes TEXT NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX lots_expiry ON lots(expiry)');
        },
      ),
    );
    final original = example(name: 'Inventaire existant');
    await legacy.insert('lots', original.toMap());
    await legacy.close();

    expect((await repo.all()).single.toMap(), original.toMap());
    expect(await repo.shoppingItems(), isEmpty);
    const purchased = (key: 'lait', name: 'Lait', bought: true);
    await repo.saveShoppingItem((key: 'lait', name: 'Lait', bought: false));
    await repo.saveShoppingItem(purchased);
    await repo.save(
      original.withStatus(LotStatus.consumed, DateTime.utc(2026, 12, 1)),
    );
    await repo.close();
    final reopened = SqliteLotRepository(
      AppDatabase(factory: databaseFactoryFfi, databasePath: path),
    );
    try {
      final restored = (await reopened.all()).single;
      expect(restored.id, original.id);
      expect(restored.createdAt, original.createdAt);
      expect(restored.status, LotStatus.consumed);
      expect(await reopened.shoppingItems(), [purchased]);
      await reopened.deleteShoppingItem('lait');
      await reopened.close();
      expect(await reopened.shoppingItems(), isEmpty);
      expect((await reopened.all()).single.toMap(), restored.toMap());
    } finally {
      await reopened.close();
    }
  });

  test('CRUD SQLite persiste après fermeture et réouverture', () async {
    expect(await repo.all(), isEmpty);
    await repo.save(example(name: "L'ail ; DROP TABLE lots"));
    await repo.close();
    final initial = (await repo.all()).single;
    await repo.save(
      initial.withStatus(LotStatus.consumed, DateTime.utc(2026, 11, 5)),
    );
    await repo.close();
    final edited = (await repo.all()).single;
    expect(edited.id, initial.id);
    expect(edited.createdAt, initial.createdAt);
    expect(edited.status, LotStatus.consumed);
    expect(edited.updatedAt, DateTime.utc(2026, 11, 5));
    await repo.delete(edited.id);
    await repo.close();
    expect(await repo.all(), isEmpty);
  });
  test(
    'fusion atomique : erreur SQL annule aussi les premières lignes',
    () async {
      await repo.all();
      final db = await databaseFactoryFfi.openDatabase(path);
      await db.execute(
        "CREATE TRIGGER fail_import BEFORE INSERT ON lots WHEN NEW.name = 'Échec' BEGIN SELECT RAISE(ABORT, 'simulation'); END",
      );
      await expectLater(
        repo.merge([
          example(),
          example(id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb', name: 'Échec'),
        ]),
        throwsA(isA<Exception>()),
      );
      expect(await repo.all(), isEmpty);
      // L'échec d'une transaction ne doit pas bloquer les requêtes suivantes.
      await repo.save(example(name: 'Après échec'));
      expect((await repo.all()).single.name, 'Après échec');
    },
  );
  test(
    'fusion sur disque ne duplique pas et ignore les versions anciennes',
    () async {
      await repo.save(example(updated: DateTime.utc(2026, 11, 5)));
      await repo.merge([example(name: 'Ancien')]);
      expect((await repo.all()).single.name, 'Yaourts');
      await repo.merge([
        example(name: 'Nouveau', updated: DateTime.utc(2026, 11, 6)),
      ]);
      await repo.close();
      expect((await repo.all()).single.name, 'Nouveau');
    },
  );

  test('fermeture attend les écritures déjà demandées', () async {
    final save = repo.save(example());
    final close = repo.close();
    await Future.wait([save, close]);
    expect((await repo.all()).single.id, example().id);
  });

  test('fusion renvoie aussi les lots déjà présents sur disque', () async {
    await repo.save(example(name: 'Existant'));
    final merged = await repo.merge([
      example(id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb', name: 'Importé'),
    ]);
    expect(merged.map((lot) => lot.name), containsAll(['Existant', 'Importé']));
    expect(merged, hasLength(2));
    await repo.close();
    expect(
      (await repo.all()).map((lot) => lot.toMap()),
      merged.map((lot) => lot.toMap()),
    );
  });
}
