import 'food_lot.dart';

/// Bilan global indépendant de la recherche et des widgets.
class PantrySummary {
  PantrySummary.fromLots(Iterable<FoodLot> lots, DateTime now) {
    final byPlace = {for (final place in StoragePlace.values) place: 0};
    var soon = 0;
    var expired = 0;
    var consumed = 0;
    var discarded = 0;

    for (final lot in lots) {
      switch (lot.status) {
        case LotStatus.available:
          byPlace[lot.place] = byPlace[lot.place]! + 1;
          if (lot.dueSoon(now)) soon++;
          if (lot.daysLeft(now) < 0) expired++;
        case LotStatus.consumed:
          consumed++;
        case LotStatus.discarded:
          discarded++;
      }
    }

    stockByPlace = Map.unmodifiable(byPlace);
    stockCount = byPlace.values.fold(0, (total, count) => total + count);
    soonCount = soon;
    expiredCount = expired;
    consumedCount = consumed;
    discardedCount = discarded;
  }

  late final Map<StoragePlace, int> stockByPlace;
  late final int stockCount;
  late final int soonCount;
  late final int expiredCount;
  late final int consumedCount;
  late final int discardedCount;

  double get usedRatio {
    final finished = consumedCount + discardedCount;
    return finished == 0 ? 0 : consumedCount / finished;
  }
}
