import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/planner/models/meal_plan.dart';

/// Contrato local del planificador.
///
/// Igual que recetas, este límite permite agregar sincronización después sin
/// introducir Supabase en la UI.
abstract interface class PlannerRepository {
  Future<MealPlan?> getOpenPlan();

  Future<List<MealPlan>> getCompletedPlans();

  Future<void> savePlan(MealPlan plan);

  Future<List<PlannedMeal>> getForPlan(String planId);

  Future<List<PlannedMeal>> getForWeek(DateTime weekStart);

  Future<void> save(PlannedMeal meal);

  Future<void> deleteById(String id);
}
