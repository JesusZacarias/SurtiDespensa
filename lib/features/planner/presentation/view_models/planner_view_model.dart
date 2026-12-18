import 'package:flutter/foundation.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/meal_plan.dart';
import 'package:surtidespensa/features/planner/models/planned_ingredient.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/serving_scale.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list_generator.dart';
import 'package:uuid/uuid.dart';

enum PlannerStatus { initial, loading, success, failure }

/// Coordina el único plan abierto del usuario.
///
/// Para anotar: un ViewModel no dibuja widgets ni escribe SQL; convierte
/// acciones de la pantalla en operaciones de repositorios y expone estado.
class PlannerViewModel extends ChangeNotifier {
  PlannerViewModel(
    this._plannerRepository,
    this._recipeRepository,
    this._shoppingRepository,
  );

  final PlannerRepository _plannerRepository;
  final RecipeRepository _recipeRepository;
  final ShoppingRepository _shoppingRepository;
  final ShoppingListGenerator _generator = ShoppingListGenerator();
  final ServingScale _servingScale = const ServingScale();
  final Uuid _uuid = const Uuid();

  PlannerStatus _status = PlannerStatus.initial;
  PlannerStatus get status => _status;
  MealPlan? _plan;
  MealPlan? get plan => _plan;
  List<PlannedMeal> _meals = const [];
  List<PlannedMeal> get meals => _meals;
  List<Recipe> _recipes = const [];
  List<Recipe> get recipes => _recipes;
  ShoppingList? _shoppingList;
  String? _errorMessage;
  String? get errorMessage => _errorMessage;
  bool _isFinalizingPlan = false;
  bool get isFinalizingPlan => _isFinalizingPlan;

  List<DateTime> get days => _plan?.days ?? const [];
  DateTime get weekStart =>
      _plan?.startDate ?? DateOnly.normalize(DateTime.now());
  bool get isPastWeek => false;
  bool get isCurrentWeek => true;
  bool get isFutureWeek => false;
  bool get isPurchaseCompleted => false;
  bool get isPlanLocked => false;
  bool get isDuplicatingWeek => false;
  bool get hasDraftShoppingList => _shoppingList != null;
  bool get hasRecipeMeals => _meals.any((meal) => !meal.isFreeMeal);
  bool get hasOnlyFreeMeals => _meals.isNotEmpty && !hasRecipeMeals;
  bool get canFinalizePlan => _plan != null && hasRecipeMeals;

  List<PlannedMeal> mealsFor(DateTime date) {
    final day = DateOnly.normalize(date);
    return _meals.where((meal) => meal.date == day).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
  }

  Future<void> load() async {
    _status = PlannerStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _plan = await _plannerRepository.getOpenPlan();
      _recipes = await _recipeRepository.getAll();
      if (_plan == null) {
        _meals = const [];
        _shoppingList = null;
      } else {
        final results = await Future.wait([
          _plannerRepository.getForPlan(_plan!.id),
          _shoppingRepository.getForPlan(_plan!.id),
        ]);
        _meals = results[0] as List<PlannedMeal>;
        _shoppingList = results[1] as ShoppingList?;
      }
      _status = PlannerStatus.success;
    } on Object {
      _status = PlannerStatus.failure;
      _errorMessage = 'No se pudo cargar la planeación.';
    }
    notifyListeners();
  }

  Future<bool> createPlan(DateTime startDate, DateTime endDate) async {
    if (_plan != null) {
      _errorMessage = 'Concluye el plan actual antes de iniciar otro.';
      notifyListeners();
      return false;
    }
    try {
      final plan = MealPlan(
        id: _uuid.v4(),
        startDate: startDate,
        endDate: endDate,
      );
      await _plannerRepository.savePlan(plan);
      _plan = plan;
      _meals = const [];
      notifyListeners();
      return true;
    } on ArgumentError catch (error) {
      _errorMessage = error.message?.toString() ?? 'Periodo inválido.';
      notifyListeners();
      return false;
    }
  }

  Future<void> addRecipe({
    required Recipe recipe,
    required DateTime date,
    required MealMoment moment,
    int? servings,
    String? customMoment,
  }) => _saveNewMeal(
    date: date,
    moment: moment,
    displayName: recipe.name,
    // La receta ya expresa para cuántas personas fue diseñada. El campo se
    // conserva internamente para un futuro modo avanzado de porciones.
    servings: recipe.baseServings,
    recipeId: recipe.id,
    customMoment: customMoment,
  );

  Future<void> addFreeMeal({
    required String label,
    required DateTime date,
    required MealMoment moment,
    String? customMoment,
  }) => _saveNewMeal(
    date: date,
    moment: moment,
    displayName: label,
    servings: 1,
    customMoment: customMoment,
  );

  Future<void> _saveNewMeal({
    required DateTime date,
    required MealMoment moment,
    required String displayName,
    required int servings,
    String? recipeId,
    String? customMoment,
  }) async {
    final plan = _plan;
    if (plan == null || !plan.contains(date)) return;
    await _plannerRepository.save(
      PlannedMeal(
        id: _uuid.v4(),
        planId: plan.id,
        date: date,
        moment: moment,
        customMoment: customMoment,
        recipeId: recipeId,
        displayName: displayName,
        servings: servings,
        position: mealsFor(date).length,
      ),
    );
    await _refreshShoppingList();
    await load();
  }

  Future<void> moveMeal(PlannedMeal meal, DateTime targetDate) async {
    if (_plan?.contains(targetDate) != true) return;
    final target = DateOnly.normalize(targetDate);
    if (target == meal.date) return;
    await _plannerRepository.save(
      meal.copyWith(date: target, position: mealsFor(target).length),
    );
    await _refreshShoppingList();
    await load();
  }

  Future<void> togglePrepared(PlannedMeal meal) async {
    await _plannerRepository.save(meal.copyWith(isPrepared: !meal.isPrepared));
    await load();
  }

  Future<void> deleteMeal(String id) async {
    await _plannerRepository.deleteById(id);
    await _refreshShoppingList();
    await load();
  }

  Future<bool> finalizePlan() async {
    final plan = _plan;
    if (plan == null || !hasRecipeMeals || _isFinalizingPlan) return false;
    _isFinalizingPlan = true;
    notifyListeners();
    try {
      await _regenerateShoppingList(createIfMissing: true);
      _plan = plan.copyWith(status: MealPlanStatus.shopping);
      await _plannerRepository.savePlan(_plan!);
      return true;
    } on Object {
      _errorMessage = 'No se pudo enviar el plan a Compras.';
      return false;
    } finally {
      _isFinalizingPlan = false;
      notifyListeners();
    }
  }

  List<PlannedIngredient> ingredientsFor(PlannedMeal meal) {
    if (meal.isFreeMeal) return const [];
    final recipe = _recipes
        .where((value) => value.id == meal.recipeId)
        .firstOrNull;
    if (recipe == null) return const [];
    final factor = _servingScale.factor(
      baseServings: recipe.baseServings,
      desiredServings: meal.servings,
    );
    return recipe.ingredients
        .map(
          (item) => PlannedIngredient(
            name: item.ingredient.name,
            quantity: item.quantity.value * factor,
            unit: item.unit,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _refreshShoppingList() async {
    if (_shoppingList != null) await _regenerateShoppingList();
  }

  Future<void> _regenerateShoppingList({bool createIfMissing = false}) async {
    final plan = _plan;
    if (plan == null) return;
    final previous = await _shoppingRepository.getForPlan(plan.id);
    if (previous == null && !createIfMissing) return;
    final generated = _generator.generate(
      weekStart: plan.startDate,
      endDate: plan.endDate,
      planId: plan.id,
      meals: await _plannerRepository.getForPlan(plan.id),
      recipes: await _recipeRepository.getAll(),
      previous: previous,
    );
    await _shoppingRepository.save(generated);
    _shoppingList = generated;
  }

  // Compatibilidad temporal con pruebas/enlaces del MVP semanal anterior.
  Future<void> changeWeek(int offset) async {}
  Future<void> goToCurrentWeek() async => load();
  Future<int> duplicateRecipesToCurrentWeek() async => 0;
}
