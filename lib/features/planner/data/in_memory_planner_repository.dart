import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/planner/models/meal_plan.dart';

class InMemoryPlannerRepository implements PlannerRepository {
  InMemoryPlannerRepository({List<PlannedMeal> initialMeals = const []})
    : _meals = {for (final meal in initialMeals) meal.id: meal};

  final Map<String, PlannedMeal> _meals;
  final Map<String, MealPlan> _plans = {};

  @override
  Future<MealPlan?> getOpenPlan() async =>
      _plans.values.where((plan) => plan.isOpen).firstOrNull;

  @override
  Future<List<MealPlan>> getCompletedPlans() async =>
      _plans.values.where((plan) => !plan.isOpen).toList();

  @override
  Future<void> savePlan(MealPlan plan) async => _plans[plan.id] = plan;

  @override
  Future<List<PlannedMeal>> getForPlan(String planId) async =>
      _meals.values.where((meal) => meal.planId == planId).toList()
        ..sort(_compareMeals);

  @override
  Future<void> deleteById(String id) async => _meals.remove(id);

  @override
  Future<List<PlannedMeal>> getForWeek(DateTime weekStart) async {
    final start = DateOnly.weekStart(weekStart);
    final end = start.add(const Duration(days: 7));
    return _meals.values
        .where((meal) => !meal.date.isBefore(start) && meal.date.isBefore(end))
        .toList()
      ..sort(_compareMeals);
  }

  @override
  Future<void> save(PlannedMeal meal) async => _meals[meal.id] = meal;

  static int _compareMeals(PlannedMeal left, PlannedMeal right) {
    final dateComparison = left.date.compareTo(right.date);
    return dateComparison != 0
        ? dateComparison
        : left.position.compareTo(right.position);
  }
}
