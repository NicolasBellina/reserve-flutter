import 'package:flutter/foundation.dart';

import '../models/backup_preview.dart';
import '../models/food_lot.dart';
import '../models/pantry_summary.dart';
import '../models/shopping_item.dart';
import '../repositories/lot_repository.dart';
import '../services/backup_codec.dart';

enum LoadState { loading, success, empty, error }

enum LotFilter {
  stock('En stock'),
  soon('Sous 3 jours'),
  expired('Date dépassée'),
  consumed('Consommés'),
  discarded('Jetés'),
  all('Tous');

  const LotFilter(this.label);
  final String label;
}

class PantryController extends ChangeNotifier {
  PantryController(this._repository, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final LotRepository _repository;
  final DateTime Function() clock;
  final _codec = BackupCodec();
  List<FoodLot> _lots = const [];
  final _shopping = <String, ShoppingItem>{};
  List<ShoppingItem> get shoppingItems => _shopping.values.toList()
    ..sort(
      (a, b) => a.bought == b.bought
          ? a.key.compareTo(b.key)
          : a.bought
          ? 1
          : -1,
    );

  bool needsBuying(String name) => _shopping[_normalize(name)]?.bought == false;
  LoadState _state = LoadState.loading;
  String _query = '';
  LotFilter _filter = LotFilter.stock;
  String? _error;
  bool _busy = false;
  bool _disposed = false;
  LoadState get state => _state;
  String get query => _query;
  LotFilter get filter => _filter;
  String? get error => _error;
  bool get busy => _busy;

  bool get isReady => _state == LoadState.success || _state == LoadState.empty;
  List<FoodLot> get lots => _lots;
  PantrySummary get summary => PantrySummary.fromLots(_lots, clock());

  FoodLot? lotById(String id) {
    for (final lot in _lots) {
      if (lot.id == id) return lot;
    }
    return null;
  }

  List<FoodLot> get visible {
    final now = clock();
    final needle = _normalize(_query);
    return _lots.where((e) {
      final matches = switch (_filter) {
        LotFilter.stock => e.status == LotStatus.available,
        LotFilter.soon => e.dueSoon(now),
        LotFilter.expired =>
          e.status == LotStatus.available && e.daysLeft(now) < 0,
        LotFilter.consumed => e.status == LotStatus.consumed,
        LotFilter.discarded => e.status == LotStatus.discarded,
        LotFilter.all => true,
      };
      return matches &&
          _normalize('${e.name} ${e.notes} ${e.place.label}').contains(needle);
    }).toList()..sort((a, b) {
      final date = a.expiry.compareTo(b.expiry);
      return date == 0 ? a.name.compareTo(b.name) : date;
    });
  }

  String _normalize(String value) {
    var result = value.toLowerCase();
    const source = 'àâäéèêëîïôöùûüç';
    const target = 'aaaeeeeiioouuuc';
    for (var i = 0; i < source.length; i++) {
      result = result.replaceAll(source[i], target[i]);
    }
    return result.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  void setQuery(String value) {
    if (_disposed || _query == value) return;
    _query = value;
    _notify();
  }

  void setFilter(LotFilter value) {
    if (_disposed || _filter == value) return;
    _filter = value;
    _notify();
  }

  void refreshDates() => _notify();
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _setDataState() {
    _state = _lots.isEmpty ? LoadState.empty : LoadState.success;
  }

  Future<void> load() async {
    if (_disposed || _busy) return;
    _busy = true;
    _state = LoadState.loading;
    _error = null;
    _notify();
    try {
      final lots = await _repository.all();
      final shopping = await _repository.shoppingItems();
      if (_disposed) return;
      _lots = List.unmodifiable(lots);
      _shopping
        ..clear()
        ..addEntries(shopping.map((item) => MapEntry(item.key, item)));
      _setDataState();
    } catch (e) {
      if (_disposed) return;
      _state = LoadState.error;
      _error = 'Impossible de lire le garde-manger. Réessayez.';
      debugPrint('Lecture SQLite : ${e.runtimeType}');
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> _write<T>(
    Future<T> Function() action,
    void Function(T result) apply,
  ) async {
    if (_disposed || _busy || !isReady) {
      return false;
    }
    _busy = true;
    _error = null;
    _notify();
    try {
      final result = await action();
      if (!_disposed) {
        apply(result);
        _setDataState();
      }
      return true;
    } catch (e) {
      if (_disposed) return false;
      _error =
          "Enregistrement impossible. Vos données restent inchangées. Réessayez.";
      debugPrint('Écriture SQLite : ${e.runtimeType}');
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> save(FoodLot lot) => _write(() => _repository.save(lot), (_) {
    _lots = List.unmodifiable([
      ..._lots.where((item) => item.id != lot.id),
      lot,
    ]);
  });

  Future<bool> delete(String id) => _write(() => _repository.delete(id), (_) {
    _lots = List.unmodifiable(_lots.where((lot) => lot.id != id));
  });

  Future<bool> addToShopping(String name) {
    final key = _normalize(name);
    if (key.isEmpty || needsBuying(name)) return Future.value(false);
    return _saveShopping((key: key, name: name.trim(), bought: false));
  }

  Future<bool> setBought(ShoppingItem item, bool bought) =>
      _saveShopping((key: item.key, name: item.name, bought: bought));

  Future<bool> _saveShopping(ShoppingItem item) => _write(
    () => _repository.saveShoppingItem(item),
    (_) => _shopping[item.key] = item,
  );

  Future<bool> removeShopping(String key) => _write(
    () => _repository.deleteShoppingItem(key),
    (_) => _shopping.remove(key),
  );

  Future<bool> setStatus(String id, LotStatus status) async {
    final lot = lotById(id);
    if (lot == null) return false;
    return save(lot.withStatus(status, clock()));
  }

  /// Valide la sauvegarde et prépare la confirmation, sans modifier les données.
  BackupPreview previewBackup(String text) {
    final incoming = _codec.decode(text);
    final current = {for (final lot in _lots) lot.id: lot};
    var added = 0;
    var updated = 0;
    for (final lot in incoming) {
      final old = current[lot.id];
      if (old == null) {
        added++;
      } else if (lot.updatedAt.isAfter(old.updatedAt)) {
        updated++;
      }
    }
    return BackupPreview(
      total: incoming.length,
      added: added,
      updated: updated,
    );
  }

  String exportBackup() => _codec.encode(_lots, clock());
  Future<bool> importBackup(String text) async {
    // Valide tout le fichier avant de demander une écriture.
    final incoming = _codec.decode(text);
    return _write(() => _repository.merge(incoming), (persisted) {
      _lots = List.unmodifiable(persisted);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
