import 'package:surtidespensa/core/utils/date_only.dart';

/// Periodo flexible que el usuario desea surtir y cocinar.
///
/// No se llama `Week` porque puede cubrir, por ejemplo, de miércoles a martes.
/// La regla del MVP permite un solo plan abierto y limita el periodo a 14 días
/// para que la lista siga siendo manejable.
enum MealPlanStatus { planning, shopping, completed }

class MealPlan {
  MealPlan({
    required String id,
    required DateTime startDate,
    required DateTime endDate,
    this.status = MealPlanStatus.planning,
    this.completedAt,
  }) : id = id.trim(),
       startDate = DateOnly.normalize(startDate),
       endDate = DateOnly.normalize(endDate) {
    if (this.id.isEmpty) throw ArgumentError('El plan necesita un id');
    if (this.endDate.isBefore(this.startDate)) {
      throw ArgumentError('La fecha final no puede ser anterior a la inicial');
    }
    if (this.endDate.difference(this.startDate).inDays > 13) {
      throw ArgumentError('Un plan puede abarcar como máximo 14 días');
    }
  }

  final String id;
  final DateTime startDate;
  final DateTime endDate;
  final MealPlanStatus status;
  final DateTime? completedAt;

  bool get isOpen => status != MealPlanStatus.completed;
  bool get hasShoppingList => status == MealPlanStatus.shopping;
  int get dayCount => endDate.difference(startDate).inDays + 1;

  List<DateTime> get days => List.generate(
    dayCount,
    (index) => startDate.add(Duration(days: index)),
    growable: false,
  );

  bool contains(DateTime date) {
    final day = DateOnly.normalize(date);
    return !day.isBefore(startDate) && !day.isAfter(endDate);
  }

  MealPlan copyWith({MealPlanStatus? status, DateTime? completedAt}) =>
      MealPlan(
        id: id,
        startDate: startDate,
        endDate: endDate,
        status: status ?? this.status,
        completedAt: completedAt ?? this.completedAt,
      );
}
