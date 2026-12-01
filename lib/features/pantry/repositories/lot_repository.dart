import '../models/food_lot.dart';
import '../models/shopping_item.dart';

abstract class LotRepository {
  Future<List<FoodLot>> all();
  Future<void> save(FoodLot lot);
  Future<void> delete(String id);
  Future<List<ShoppingItem>> shoppingItems();
  Future<void> saveShoppingItem(ShoppingItem item);
  Future<void> deleteShoppingItem(String key);

  /// Fusion atomique : seuls les lots absents ou plus récents sont importés.
  /// Renvoie l'inventaire réellement enregistré à la fin de la transaction.
  Future<List<FoodLot>> merge(List<FoodLot> lots);

  /// Attend les opérations déjà demandées avant de fermer le stockage.
  /// Une opération ultérieure peut rouvrir la base.
  Future<void> close();
}
