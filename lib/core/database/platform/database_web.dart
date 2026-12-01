import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../app_database.dart';

AppDatabase createDatabase() =>
    AppDatabase(factory: databaseFactoryFfiWeb, databasePath: 'reserve.db');
