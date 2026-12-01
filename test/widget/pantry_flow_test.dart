import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reserve/app.dart';
import 'package:reserve/core/platform/document_service.dart';
import 'package:reserve/features/pantry/models/food_lot.dart';
import 'package:reserve/features/pantry/services/backup_codec.dart';

import '../support/fake_lot_repository.dart';

Future<void> tap(WidgetTester tester, Finder target) async {
  if (find.byType(SnackBar).evaluate().isNotEmpty) {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      220,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Aliment *'),
    'Lentilles',
  );
  await tap(tester, find.text('Choisir la date *'));
  await tap(tester, find.text('OK'));
}

void main() {
  testWidgets('depuis la fiche : acheter et remettre un article sur la liste', (
    tester,
  ) async {
    final repo = FakeRepository([example(name: 'Crème')]);
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Crème'));
    await tap(tester, find.text('Ajouter aux courses'));
    expect(find.text('Déjà sur la liste de courses'), findsOneWidget);
      await tap(tester, find.byType(BackButton));
    await tap(tester, find.text('Courses'));
    await tester.enterText(find.byType(TextField), ' creme ');
    await tap(tester, find.byTooltip('Ajouter aux courses'));
    expect(find.text('Cet article est déjà à acheter.'), findsOneWidget);
    await tap(tester, find.text('Crème'));
    expect(find.text('Achetés'), findsOneWidget);
    expect((await repo.shoppingItems()).single.bought, isTrue);
    await tap(tester, find.byTooltip('Ajouter aux courses'));
    expect(find.text('Achetés'), findsNothing);
    expect((await repo.shoppingItems()).single.bought, isFalse);
    expect(repo.items.single.quantity, 4);
    expect(repo.items.single.status, LotStatus.available);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('courses sans stock : une écriture refusée conserve la saisie', (
    tester,
  ) async {
    final repo = FakeRepository()..failWrite = true;
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Courses'));
    await tester.enterText(find.byType(TextField), 'Pain');
    await tap(tester, find.byTooltip('Ajouter aux courses'));
    expect(find.textContaining('Enregistrement impossible'), findsOneWidget);
    expect(await repo.shoppingItems(), isEmpty);
    repo.failWrite = false;
    await tap(tester, find.byTooltip('Ajouter aux courses'));
    expect(find.widgetWithText(CheckboxListTile, 'Pain'), findsOneWidget);
    await tap(tester, find.byTooltip('Retirer Pain des courses'));
    expect(find.textContaining('Votre liste est vide'), findsOneWidget);
    expect(await repo.shoppingItems(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'formulaire validé, création, modification et suppression confirmée',
    (tester) async {
      final repo = FakeRepository();
      await tester.pumpWidget(ReserveApp(repository: repo));
      await tester.pumpAndSettle();
      expect(find.text('Votre réserve commence ici'), findsOneWidget);
      await tap(tester, find.text('Ajouter mon premier aliment'));
      await tap(tester, find.text('Enregistrer'));
      expect(repo.items, isEmpty);
      await tester.drag(find.byType(ListView), const Offset(0, 1200));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez le nom de l’aliment.'), findsOneWidget);
      await fill(tester);
      await tap(tester, find.text('Enregistrer'));
      expect(repo.items.single.name, 'Lentilles');
      await tap(tester, find.text('Lentilles'));
      await tap(tester, find.text('Modifier'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Aliment *'),
        'Lentilles vertes',
      );
      await tap(tester, find.text('Enregistrer'));
      expect(repo.items.single.name, 'Lentilles vertes');
      await tap(tester, find.text('Supprimer'));
      await tap(tester, find.text('Annuler'));
      expect(repo.items, hasLength(1));
      await tap(tester, find.text('Supprimer'));
      await tap(tester, find.widgetWithText(FilledButton, 'Supprimer'));
      expect(repo.items, isEmpty);
      expect(find.text('Votre réserve commence ici'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'échec écriture conserve le formulaire et permet une nouvelle tentative',
    (tester) async {
      final repo = FakeRepository()..failWrite = true;
      await tester.pumpWidget(ReserveApp(repository: repo));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Ajouter mon premier aliment'));
      await fill(tester);
      await tap(tester, find.text('Enregistrer'));
      expect(repo.items, isEmpty);
      expect(find.textContaining('Enregistrement impossible'), findsOneWidget);
      repo.failWrite = false;
      await tap(tester, find.text('Enregistrer'));
      expect(repo.items.single.name, 'Lentilles');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('erreur de lecture visible puis réessayer', (tester) async {
    final repo = FakeRepository()..failRead = true;
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    expect(find.text('Lecture impossible'), findsOneWidget);
    repo.failRead = false;
    await tap(tester, find.text('Réessayer'));
    expect(find.text('Votre réserve commence ici'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('chargement réellement visible', (tester) async {
    final repo = FakeRepository()..blocker = Completer<void>();
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pump();
    expect(find.text('Ouverture du garde-manger…'), findsOneWidget);
    repo.blocker!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Votre réserve commence ici'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('JSON invalide refusé sans changement', (tester) async {
    final repo = FakeRepository([example()]);
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Sauvegardes'));
    await tester.scrollUntilVisible(
      find.byType(TextField),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.enterText(find.byType(TextField), '{invalide');
    await tap(tester, find.text('Vérifier et importer'));
    expect(find.textContaining('Sauvegarde invalide'), findsOneWidget);
    expect(repo.items, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('aperçu JSON annulable puis fusion confirmée', (tester) async {
    final repo = FakeRepository([example()]);
    final backup = BackupCodec().encode([
      example(name: 'Yaourts bio', updated: DateTime.utc(2026, 11, 5)),
      example(id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb', name: 'Riz'),
    ], DateTime.utc(2026, 11, 5));
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Sauvegardes'));
    await tester.scrollUntilVisible(
      find.byType(TextField),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.enterText(find.byType(TextField), backup);
    await tester.ensureVisible(find.text('Vérifier et importer'));
    await tester.tap(find.text('Vérifier et importer'));
    // L'indicateur reste animé pendant l'attente de confirmation du dialogue.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.textContaining('1 ajout(s), 1 mise(s) à jour.'),
      findsOneWidget,
    );
    expect(repo.items.single.name, 'Yaourts');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(repo.items.single.name, 'Yaourts');

    await tester.tap(find.text('Vérifier et importer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Importer'));
    await tester.pumpAndSettle();
    expect(
      repo.items.map((lot) => lot.name),
      containsAll(['Yaourts bio', 'Riz']),
    );
    expect(repo.items, hasLength(2));
    expect(find.textContaining('Import terminé'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('petit écran et texte agrandi restent défilants', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(ReserveApp(repository: FakeRepository()));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Ajouter mon premier aliment'));
    await tap(tester, find.text('Enregistrer'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('recherche et filtres ne changent pas le bilan global', (
    tester,
  ) async {
    final repo = FakeRepository([
      example(name: 'Crème fraîche'),
      example(
        id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
        name: 'Riz',
        status: LotStatus.consumed,
      ),
    ]);
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Rechercher'),
      'creme',
    );
    await tester.pumpAndSettle();
    expect(find.text('Crème fraîche'), findsOneWidget);
    expect(find.text('Riz'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextField, 'Rechercher'),
      'introuvable',
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Bilan'));
    await tap(tester, find.text('Ce qui a été utilisé'));
    expect(find.text('1 consommé(s) • 0 jeté(s)'), findsOneWidget);
    expect(
      find.text('100 % des lots terminés ont été consommés.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sélecteur Android : annulation puis import confirmé', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() {
      messenger.setMockMethodCallHandler(DocumentService.channel, null);
    });
    final repo = FakeRepository();
    String? selected;
    messenger.setMockMethodCallHandler(DocumentService.channel, (call) async {
      expect(call.method, 'import');
      return selected;
    });
    await tester.pumpWidget(ReserveApp(repository: repo));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Sauvegardes'));
    await tap(tester, find.text('Choisir un fichier JSON'));
    expect(repo.items, isEmpty);
    expect(find.byType(AlertDialog), findsNothing);

    selected = BackupCodec().encode([
      example(name: 'Import natif'),
    ], DateTime.utc(2026, 11, 5));
    await tester.tap(find.text('Choisir un fichier JSON'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Importer cette sauvegarde ?'), findsOneWidget);
    expect(repo.items, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Importer'));
    await tester.pumpAndSettle();
    expect(repo.items.single.name, 'Import natif');
    expect(find.textContaining('Import terminé'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
