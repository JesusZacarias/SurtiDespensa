import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';

class InMemoryShoppingRepository implements ShoppingRepository {
  final Map<String, ShoppingList> _lists = {};

  @override
  Future<ShoppingList?> getForPlan(String planId) async =>
      _lists.values.where((list) => list.planId == planId).firstOrNull;

  @override
  Future<List<ShoppingItem>> getCarryOverItems() async {
    final completed = _lists.values.where((list) => list.isCompleted).toList()
      ..sort(
        (a, b) => (b.completedAt ?? DateTime(0)).compareTo(
          a.completedAt ?? DateTime(0),
        ),
      );
    if (completed.isEmpty) return const [];
    return completed.first.items
        .where((item) => item.resolution == ShoppingItemResolution.carriedOver)
        .toList();
  }

  @override
  Future<List<ShoppingList>> getCompleted() async {
    return _lists.values.where((list) => list.isCompleted).toList()
      ..sort((a, b) => b.weekStart.compareTo(a.weekStart));
  }

  @override
  Future<ShoppingList?> getForWeek(DateTime weekStart) async {
    return _lists[DateOnly.encode(DateOnly.weekStart(weekStart))];
  }

  @override
  Future<void> save(ShoppingList list) async {
    _lists[DateOnly.encode(list.weekStart)] = list;
  }
}
