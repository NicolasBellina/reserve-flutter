import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Configuration du schéma et cycle de vie de l'unique base de l'application.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.databasePath})
    : _factory = factory ?? databaseFactory;

  static const schemaVersion = 2;

  static Future<void> _createShoppingTable(Database db) => db.execute('''
    CREATE TABLE shopping_items (
      item_key TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL,
      bought INTEGER NOT NULL CHECK(bought IN (0, 1))
    )
  ''');

  final DatabaseFactory _factory;
  final String? databasePath;
  Database? _database;
  Future<void> _pending = Future.value();

  /// Sérialise les accès et la fermeture ; une erreur ne bloque pas la suite.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<Database> _open() async => _database ??= await _factory.openDatabase(
    databasePath ?? p.join(await _factory.getDatabasesPath(), 'reserve.db'),
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onCreate: (db, version) async {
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
        await _createShoppingTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createShoppingTable(db);
      },
    ),
  );

  /// Laisse les requêtes métier au repository, sans exposer la connexion aux vues.
  Future<T> run<T>(Future<T> Function(Database database) action) =>
      _enqueue(() async => action(await _open()));

  /// Attend les accès en cours. Un accès ultérieur peut rouvrir la même base.
  Future<void> close() => _enqueue(() async {
    await _database?.close();
    _database = null;
  });
}
