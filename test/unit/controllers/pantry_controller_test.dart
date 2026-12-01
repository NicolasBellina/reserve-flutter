import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reserve/features/pantry/controllers/pantry_controller.dart';
import 'package:reserve/features/pantry/models/food_lot.dart';
import 'package:reserve/features/pantry/services/backup_codec.dart';

import '../../support/fake_lot_repository.dart';

void main() {
  late FakeRepository repo;
  late PantryController c;
  setUp(() {
    repo = FakeRepository();
    c = PantryController(repo, clock: () => DateTime(2026, 11, 5));
  });
  tearDown(() => c.dispose());
  test('loading, empty et erreur récupérable', () async {
    repo.blocker = Completer<void>();
    final load = c.load();
    expect(c.state, LoadState.loading);
    repo.blocker!.complete();
    await load;
    expect(c.state, LoadState.empty);
    repo.failRead = true;
    await c.load();
    expect(c.state, LoadState.error);
    repo.failRead = false;
    await c.load();
    expect(c.state, LoadState.empty);
  });
  test('recherche sans accents combinée au filtre, bilan global', () async {
    repo.items = [
      example(name: 'Crème'),
      example(
        id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
        status: LotStatus.consumed,
      ),
    ];
    await c.load();
    c.setQuery('creme');
    c.setFilter(LotFilter.soon);
    expect(c.visible.single.name, 'Crème');
    expect(c.summary.consumedCount, 1);
    expect(c.summary.soonCount, 1);
    c.setQuery('introuvable');
    expect(c.visible, isEmpty);
    expect(c.summary.stockCount, 1);
  });
  test('recherche ignore casse, accents et espaces superflus', () async {
    repo.items = [example(name: 'Crème fraîche')];
    await c.load();
    c.setFilter(LotFilter.soon);
    c.setQuery('  CRÈME   fraîche  ');
    expect(c.visible.single.name, 'Crème fraîche');
    c.setQuery(' refrigerateur ');
    expect(c.visible, hasLength(1));
    c.setQuery('   ');
    expect(c.visible, hasLength(1));
    c.setFilter(LotFilter.consumed);
    expect(c.visible, isEmpty);
  });

  test('échec écriture et suppression conservent la mémoire', () async {
    await c.load();
    repo.failWrite = true;
    expect(await c.save(example()), isFalse);
    expect(c.lots, isEmpty);
    expect(c.error, isNotNull);
    repo.failWrite = false;
    expect(await c.save(example()), isTrue);
    repo.failWrite = true;
    expect(await c.delete(example().id), isFalse);
    expect(c.lots, hasLength(1));
  });
  test('fusion idempotente privilégie modification récente', () async {
    repo.items = [example(updated: DateTime.utc(2026, 11, 4))];
    await c.load();
    final older = BackupCodec().encode([example(name: 'Ancien')], c.clock());
    await c.importBackup(older);
    expect(c.lots.single.name, 'Yaourts');
    final newer = BackupCodec().encode([
      example(name: 'Récent', updated: DateTime.utc(2026, 11, 5)),
    ], c.clock());
    await c.importBackup(newer);
    await c.importBackup(newer);
    expect(c.lots.single.name, 'Récent');
    expect(repo.items, hasLength(1));
  });
  test('import invalide ne déclenche aucune écriture', () async {
    await c.load();
    await expectLater(c.importBackup('{}'), throwsFormatException);
    expect(repo.items, isEmpty);
    expect(c.lots, isEmpty);
  });
  test(
    'aperçu de fusion compte les changements sans modifier les lots',
    () async {
      repo.items = [
        example(updated: DateTime.utc(2026, 11, 4)),
        example(
          id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          updated: DateTime.utc(2026, 11, 5),
        ),
      ];
      await c.load();
      final incoming = BackupCodec().encode([
        example(name: 'Récent', updated: DateTime.utc(2026, 11, 5)),
        example(id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb', name: 'Ancien'),
        example(id: 'cccccccccccccccccccccccccccccccc', name: 'Nouveau'),
      ], c.clock());

      var notifications = 0;
      c.addListener(() => notifications++);
      final preview = c.previewBackup(incoming);

      expect(preview.total, 3);
      expect(preview.added, 1);
      expect(preview.updated, 1);
      expect(c.lots, hasLength(2));
      expect(c.lots.first.name, 'Yaourts');
      expect(repo.items, hasLength(2));
      expect(repo.items.first.name, 'Yaourts');
      expect(notifications, 0);

      expect(await c.importBackup(incoming), isTrue);
      final repeated = c.previewBackup(incoming);
      expect(repeated.added, 0);
      expect(repeated.updated, 0);
    },
  );
  test('aperçu invalide refuse la sauvegarde sans modifier les lots', () async {
    repo.items = [example()];
    await c.load();

    expect(() => c.previewBackup('{}'), throwsFormatException);
    expect(c.lots.single.id, example().id);
    expect(repo.items.single.id, example().id);
    expect(c.state, LoadState.success);
  });
  test('disposal pendant chargement ne notifie plus', () async {
    final repo = FakeRepository()..blocker = Completer<void>();
    final other = PantryController(repo);
    var count = 0;
    other.addListener(() => count++);
    final pending = other.load();
    other.dispose();
    repo.blocker!.complete();
    await pending;
    expect(count, 1);
  });

  test('la fusion reprend le résultat réellement persisté', () async {
    await c.load();
    // Simule une modification du disque après le chargement du contrôleur.
    repo.items = [example(name: 'Version sur disque')];
    final backup = BackupCodec().encode([], c.clock());
    expect(await c.importBackup(backup), isTrue);
    expect(c.lots.single.name, 'Version sur disque');
    expect(c.state, LoadState.success);
  });

  test(
    'changer le statut conserve identité et dates malgré une horloge en retard',
    () async {
      repo.items = [example(updated: DateTime.utc(2026, 11, 10))];
      await c.load();
      final before = c.lots.single;
      expect(await c.setStatus(before.id, LotStatus.consumed), isTrue);
      final after = c.lotById(before.id)!;
      expect(after.status, LotStatus.consumed);
      expect(after.createdAt, before.createdAt);
      expect(after.updatedAt, before.updatedAt);
      expect(c.summary.stockCount, 0);
      expect(c.summary.consumedCount, 1);
      expect(await c.setStatus('absent', LotStatus.consumed), isFalse);
    },
  );

  test('les listes exposées sont des instantanés non modifiables', () async {
    await c.load();
    await c.save(example());
    final snapshot = c.lots;
    expect(() => snapshot.clear(), throwsUnsupportedError);
    await c.delete(example().id);
    expect(snapshot, hasLength(1));
    expect(c.lots, isEmpty);
  });

  test('un contrôleur libéré ne lance plus de lecture ni écriture', () async {
    final repo = FakeRepository([example()]);
    final other = PantryController(repo);
    await other.load();
    other.dispose();
    repo.failRead = true;
    await other.load();
    expect(await other.save(example(name: 'À ignorer')), isFalse);
    expect(await other.delete(example().id), isFalse);
    expect(repo.items.single.name, 'Yaourts');
    expect(other.state, LoadState.success);
  });

  test('écritures et rechargement concurrents sont refusés', () async {
    await c.load();
    final pending = c.save(example());
    expect(c.busy, isTrue);
    expect(await c.delete(example().id), isFalse);
    await c.load();
    expect(await pending, isTrue);
    expect(c.busy, isFalse);
    expect(c.lots, hasLength(1));
    expect(repo.items, hasLength(1));
  });
}
