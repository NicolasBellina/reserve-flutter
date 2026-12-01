import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/database/platform/database_native.dart'
    if (dart.library.js_interop) 'core/database/platform/database_web.dart';
import 'features/pantry/repositories/sqlite_lot_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ReserveApp(repository: SqliteLotRepository(createDatabase())));
}
