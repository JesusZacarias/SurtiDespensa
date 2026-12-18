import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';

enum ShoppingListStatus { draft, completed }

class ShoppingList {
  ShoppingList({
    required this.id,
    required DateTime weekStart,
    required List<ShoppingItem> items,
    this.status = ShoppingListStatus.draft,
    this.completedAt,
    this.planId,
    DateTime? endDate,
  }) : weekStart = DateOnly.normalize(weekStart),
       endDate = DateOnly.normalize(
         endDate ?? DateOnly.normalize(weekStart).add(const Duration(days: 6)),
       ),
       items = List.unmodifiable(items);

  final String id;
  final DateTime weekStart;
  final List<ShoppingItem> items;
  final ShoppingListStatus status;
  final DateTime? completedAt;
  final String? planId;
  final DateTime endDate;

  DateTime get startDate => weekStart;

  int get resolvedCount => items.where((item) => item.isResolved).length;
  bool get isCompleted => status == ShoppingListStatus.completed;

  ShoppingList copyWith({
    List<ShoppingItem>? items,
    ShoppingListStatus? status,
    DateTime? completedAt,
    String? planId,
    DateTime? endDate,
  }) {
    return ShoppingList(
      id: id,
      weekStart: weekStart,
      items: items ?? this.items,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      planId: planId ?? this.planId,
      endDate: endDate ?? this.endDate,
    );
  }
}
