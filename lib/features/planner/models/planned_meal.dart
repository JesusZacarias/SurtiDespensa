import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';

/// Aparición concreta de una receta —o comida libre— en el calendario.
class PlannedMeal {
  PlannedMeal({
    required String id,
    required DateTime date,
    required this.moment,
    required String displayName,
    required this.servings,
    required this.position,
    this.recipeId,
    this.customMoment,
    this.isPrepared = false,
    this.planId,
  }) : id = id.trim(),
       date = DateOnly.normalize(date),
       displayName = displayName.trim() {
    if (this.id.isEmpty || this.displayName.isEmpty) {
      throw ArgumentError('Id y nombre de comida son obligatorios');
    }
    if (servings <= 0 || position < 0) {
      throw ArgumentError('Porciones y posición deben ser válidas');
    }
    if (moment == MealMoment.custom &&
        (customMoment == null || customMoment!.trim().isEmpty)) {
      throw ArgumentError('Un momento personalizado necesita nombre');
    }
  }

  final String id;
  final DateTime date;
  final MealMoment moment;
  final String? customMoment;
  final String? recipeId;
  final String displayName;
  final int servings;
  final int position;
  final bool isPrepared;

  /// Se deja nullable únicamente para leer registros creados por el MVP
  /// anterior. Todo plan nuevo asigna este identificador.
  final String? planId;

  bool get isFreeMeal => recipeId == null;
  String get momentLabel =>
      moment == MealMoment.custom ? customMoment!.trim() : moment.label;

  PlannedMeal copyWith({
    DateTime? date,
    MealMoment? moment,
    String? customMoment,
    String? recipeId,
    String? displayName,
    int? servings,
    int? position,
    bool? isPrepared,
    String? planId,
  }) {
    return PlannedMeal(
      id: id,
      date: date ?? this.date,
      moment: moment ?? this.moment,
      customMoment: customMoment ?? this.customMoment,
      recipeId: recipeId ?? this.recipeId,
      displayName: displayName ?? this.displayName,
      servings: servings ?? this.servings,
      position: position ?? this.position,
      isPrepared: isPrepared ?? this.isPrepared,
      planId: planId ?? this.planId,
    );
  }
}
