import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'features/pantry/controllers/pantry_controller.dart';
import 'features/pantry/repositories/lot_repository.dart';
import 'features/pantry/screens/pantry_screen.dart';

/// Possède le contrôleur et ferme le repository à la destruction de l’application.
class ReserveApp extends StatefulWidget {
  const ReserveApp({super.key, required this.repository});
  final LotRepository repository;
  @override
  State<ReserveApp> createState() => _ReserveAppState();
}

class _ReserveAppState extends State<ReserveApp> with WidgetsBindingObserver {
  late final PantryController controller;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = PantryController(widget.repository);
    unawaited(controller.load());
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => controller.refreshDates(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) controller.refreshDates();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    controller.dispose();
    unawaited(_closeRepository());
    super.dispose();
  }

  Future<void> _closeRepository() async {
    try {
      await widget.repository.close();
    } catch (error) {
      debugPrint('Fermeture SQLite : ${error.runtimeType}');
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Réserve',
    debugShowCheckedModeBanner: false,
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    home: PantryScreen(controller: controller),
  );
}
