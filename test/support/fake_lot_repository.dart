import 'dart:async';

import 'package:reserve/features/pantry/models/food_lot.dart';
import 'package:reserve/features/pantry/models/shopping_item.dart';
import 'package:reserve/features/pantry/repositories/lot_repository.dart';

FoodLot example({
  String id = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  String name = 'Yaourts',
  int quantity = 4,
  LotStatus status = LotStatus.available,
  DateTime? expiry,
  DateTime? updated,
}) => FoodLot(
  id: id,
  name: name,
  quantity: quantity,
  unit: 'pièce(s)',
  place: StoragePlace.fridge,
  status: status,
  expiry: expiry ?? DateTime(2026, 11, 7),
  createdAt: DateTime.utc(2026, 11, 1),
  updatedAt: updated ?? DateTime.utc(2026, 11, 1),
  notes: 'Nature',
);

class FakeRepository implements LotRepository {
  FakeRepository([List<FoodLot>? initial]) : items = [...?initial];
  List<FoodLot> items;
  final _shopping = <String, ShoppingItem>{};

  @override
  Future<List<ShoppingItem>> shoppingItems() async => _shopping.values.toList();

  @override
  Future<void> saveShoppingItem(ShoppingItem item) async {
    checkWrite();
    _shopping[item.key] = item;
  }

  @override
  Future<void> deleteShoppingItem(String key) async {
    checkWrite();
    _shopping.remove(key);
  }

  bool failRead = false, failWrite = false;
  Completer<void>? blocker;
  void checkWrite() {
    if (failWrite) throw StateError('disque plein simulé');
  }

  @override
  Future<List<FoodLot>> all() async {
    await blocker?.future;
    if (failRead) throw StateError('lecture simulée');
    return [...items];
  }

  @override
  Future<void> save(FoodLot lot) async {
    checkWrite();
    items = [...items.where((e) => e.id != lot.id), lot];
  }

  @override
  Future<void> delete(String id) async {
    checkWrite();
    items.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<FoodLot>> merge(List<FoodLot> lots) async {
    checkWrite();
    for (final lot in lots) {
      final old = items.where((e) => e.id == lot.id);
      if (old.isEmpty || lot.updatedAt.isAfter(old.first.updatedAt)) {
        items = [...items.where((e) => e.id != lot.id), lot];
      }
    }
    return [...items];
  }

  @override
  Future<void> close() async {}
}
