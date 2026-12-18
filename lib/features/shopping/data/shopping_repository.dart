import 'package:surtidespensa/features/shopping/models/shopping_list.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';

abstract interface class ShoppingRepository {
  Future<ShoppingList?> getForPlan(String planId);

  Future<List<ShoppingItem>> getCarryOverItems();

  Future<ShoppingList?> getForWeek(DateTime weekStart);

  Future<List<ShoppingList>> getCompleted();

  Future<void> save(ShoppingList list);
}
