import 'package:flutter_test/flutter_test.dart';
import 'package:reserve/features/pantry/models/food_lot.dart';
import 'package:reserve/features/pantry/models/pantry_summary.dart';

import '../../support/fake_lot_repository.dart';

void main() {
  final now = DateTime(2026, 11, 5, 23, 59);

  test('bilan vide sans division par zéro', () {
    final summary = PantrySummary.fromLots([], now);
    expect(summary.stockCount, 0);
    expect(summary.soonCount, 0);
    expect(summary.expiredCount, 0);
    expect(summary.usedRatio, 0);
    expect(summary.stockByPlace.values, everyElement(0));
  });

  test('échéances réservées au stock et bilan calculé en lots', () {
    final summary = PantrySummary.fromLots([
      example(expiry: DateTime(2026, 11, 5)),
      example(expiry: DateTime(2026, 11, 8), quantity: 500),
      example(expiry: DateTime(2026, 11, 9)),
      example(expiry: DateTime(2026, 11, 4)),
      example(status: LotStatus.consumed, expiry: DateTime(2026, 11, 4)),
      example(status: LotStatus.consumed),
      example(status: LotStatus.discarded),
    ], now);
    expect(summary.stockCount, 4);
    expect(summary.stockByPlace[StoragePlace.fridge], 4);
    expect(summary.stockByPlace[StoragePlace.freezer], 0);
    expect(summary.soonCount, 2);
    expect(summary.expiredCount, 1);
    expect(summary.consumedCount, 2);
    expect(summary.discardedCount, 1);
    expect(summary.usedRatio, closeTo(2 / 3, 0.0001));
    expect(
      () => summary.stockByPlace[StoragePlace.fridge] = 100,
      throwsUnsupportedError,
    );
  });
}
