import 'package:flutter/foundation.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list_generator.dart';
import 'package:uuid/uuid.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';
import 'package:surtidespensa/features/planner/models/meal_plan.dart';
import 'package:surtidespensa/core/notifications/reminder_service.dart';
import 'package:surtidespensa/features/catalog/data/product_repository.dart';

enum ShoppingStatus { initial, loading, empty, ready, completed, failure }

enum PendingItemsDecision { keepOpen, notNeeded, carryOver }

class ShoppingViewModel extends ChangeNotifier {
  ShoppingViewModel(
    this._shoppingRepository,
    this._plannerRepository,
    this._recipeRepository, {
    DateTime? initialWeekStart,
    String? initialPlanId,
    this.reminderService = const NoOpReminderService(),
    this.productRepository,
  }) : weekStart = DateOnly.normalize(initialWeekStart ?? DateTime.now()),
       _planId = initialPlanId;

  final ShoppingRepository _shoppingRepository;
  final PlannerRepository _plannerRepository;
  final RecipeRepository _recipeRepository;
  final ShoppingListGenerator _generator = ShoppingListGenerator();
  final Uuid _uuid = const Uuid();
  final String? _planId;
  final ReminderService reminderService;
  final ProductRepository? productRepository;
  MealPlan? _plan;
  MealPlan? get plan => _plan;

  final DateTime weekStart;

  ShoppingStatus _status = ShoppingStatus.initial;
  ShoppingStatus get status => _status;

  ShoppingList? _list;
  ShoppingList? get list => _list;

  List<PlannedMeal> _meals = const [];
  List<PlannedMeal> get meals => _meals;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _status = ShoppingStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _plan = await _plannerRepository.getOpenPlan();
      final planId = _planId ?? _plan?.id;
      final results = await Future.wait([
        planId == null
            ? _shoppingRepository.getForWeek(weekStart)
            : _shoppingRepository.getForPlan(planId),
        planId == null
            ? _plannerRepository.getForWeek(weekStart)
            : _plannerRepository.getForPlan(planId),
      ]);
      _list = results[0] as ShoppingList?;
      _meals = results[1] as List<PlannedMeal>;
      _status = switch (_list) {
        null => ShoppingStatus.empty,
        ShoppingList value when value.isCompleted => ShoppingStatus.completed,
        _ => ShoppingStatus.ready,
      };
    } on Object {
      _status = ShoppingStatus.failure;
      _errorMessage = 'No se pudo cargar la lista de compras.';
    }
    notifyListeners();
  }

  Future<bool> generate() async {
    if (_list?.isCompleted ?? false) return false;
    _status = ShoppingStatus.loading;
    notifyListeners();
    try {
      final plan = _plan ?? await _plannerRepository.getOpenPlan();
      final meals = plan == null
          ? await _plannerRepository.getForWeek(weekStart)
          : await _plannerRepository.getForPlan(plan.id);
      final recipes = await _recipeRepository.getAll();
      _meals = meals;
      final generated = _generator.generate(
        weekStart: plan?.startDate ?? weekStart,
        endDate: plan?.endDate,
        planId: plan?.id,
        meals: meals,
        recipes: recipes,
        previous: _list,
      );
      final carryOver = await _shoppingRepository.getCarryOverItems();
      _list = generated.copyWith(
        items: [
          ...generated.items,
          for (final item in carryOver)
            if (!generated.items.any(
              (value) =>
                  value.normalizedName == item.normalizedName &&
                  value.unit == item.unit,
            ))
              ShoppingItem(
                id: _uuid.v4(),
                name: item.name,
                normalizedName: item.normalizedName,
                quantity: item.quantity,
                unit: item.unit,
                sources: const [],
                isManual: true,
                productType: item.productType,
                neededBy: plan?.endDate,
              ),
        ],
      );
      await _shoppingRepository.save(_list!);
      await reminderService.requestPermission();
      await reminderService.scheduleFor(_list!);
      _status = ShoppingStatus.ready;
      notifyListeners();
      return true;
    } on Object {
      _status = ShoppingStatus.failure;
      _errorMessage = 'No fue posible generar la lista.';
      notifyListeners();
      return false;
    }
  }

  Future<void> addManualItem({
    required String name,
    required double quantity,
    required MeasurementUnit unit,
    ProductType productType = ProductType.household,
  }) async {
    final current =
        _list ??
        ShoppingList(
          id: _uuid.v4(),
          planId: _plan?.id,
          weekStart: _plan?.startDate ?? weekStart,
          endDate: _plan?.endDate,
          items: const [],
        );
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final item = ShoppingItem(
      id: _uuid.v4(),
      name: cleanName,
      normalizedName: cleanName.toLowerCase(),
      quantity: quantity,
      unit: unit,
      sources: const [],
      isManual: true,
      productType: productType,
      neededBy: _plan?.endDate,
    );
    await productRepository?.saveCustom(
      Product(
        id: item.id,
        name: item.name,
        category: productType.label,
        type: productType,
        preferredUnit: unit,
        isCustom: true,
      ),
    );
    await _save(current.copyWith(items: [...current.items, item]));
  }

  Future<void> togglePurchased(ShoppingItem item) async {
    await _replaceItem(
      item.copyWith(
        isPurchased: !item.isPurchased,
        inPantry: false,
        resolution: item.isPurchased
            ? ShoppingItemResolution.pending
            : ShoppingItemResolution.purchased,
      ),
    );
  }

  Future<void> toggleInPantry(ShoppingItem item) async {
    await _replaceItem(
      item.copyWith(
        inPantry: !item.inPantry,
        isPurchased: false,
        resolution: item.inPantry
            ? ShoppingItemResolution.pending
            : ShoppingItemResolution.inPantry,
      ),
    );
  }

  Future<void> markUnavailable(ShoppingItem item) => _replaceItem(
    item.copyWith(
      inPantry: false,
      isPurchased: false,
      resolution: ShoppingItemResolution.unavailable,
    ),
  );

  Future<void> setSubstitution(ShoppingItem item, String? substitution) async {
    final clean = substitution?.trim();
    await _replaceItem(
      item.copyWith(
        substitution: clean,
        clearSubstitution: clean == null || clean.isEmpty,
      ),
    );
  }

  Future<void> deleteManualItem(ShoppingItem item) async {
    if (!item.isManual || _list == null) return;
    await _save(
      _list!.copyWith(
        items: _list!.items.where((value) => value.id != item.id).toList(),
      ),
    );
  }

  /// Quita una comida del plan y recalcula inmediatamente las cantidades.
  ///
  /// La operación utiliza dos contratos locales. Cuando llegue Supabase, sus
  /// implementaciones sincronizadas podrán encolar ambas escrituras sin que
  /// esta pantalla conozca la red ni las tablas remotas.
  Future<bool> removeMeal(PlannedMeal meal) async {
    if (_list == null || _list!.isCompleted) return false;
    try {
      await _plannerRepository.deleteById(meal.id);
      _meals = _meals.where((value) => value.id != meal.id).toList();
      return await generate();
    } on Object {
      _status = ShoppingStatus.failure;
      _errorMessage = 'No se pudo retirar la comida del plan.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> complete({
    PendingItemsDecision decision = PendingItemsDecision.keepOpen,
  }) async {
    final current = _list;
    if (current == null) return false;
    final unresolved = current.items.where((item) => !item.isResolved).toList();
    if (unresolved.isNotEmpty && decision == PendingItemsDecision.keepOpen) {
      return false;
    }
    final resolution = decision == PendingItemsDecision.carryOver
        ? ShoppingItemResolution.carriedOver
        : ShoppingItemResolution.notNeeded;
    final completedItems = current.items
        .map(
          (item) =>
              item.isResolved ? item : item.copyWith(resolution: resolution),
        )
        .toList();
    await _save(
      current.copyWith(
        items: completedItems,
        status: ShoppingListStatus.completed,
        completedAt: DateTime.now(),
      ),
    );
    final plan = _plan;
    if (plan != null) {
      await _plannerRepository.savePlan(
        plan.copyWith(
          status: MealPlanStatus.completed,
          completedAt: DateTime.now(),
        ),
      );
    }
    _status = ShoppingStatus.completed;
    notifyListeners();
    return true;
  }

  Future<void> _replaceItem(ShoppingItem updated) async {
    final current = _list;
    if (current == null || current.isCompleted) return;
    await _save(
      current.copyWith(
        items: current.items
            .map((item) => item.id == updated.id ? updated : item)
            .toList(),
      ),
    );
  }

  Future<void> _save(ShoppingList list) async {
    await _shoppingRepository.save(list);
    if (list.isCompleted) {
      await reminderService.cancelFor(list.id);
    } else {
      await reminderService.scheduleFor(list);
    }
    _list = list;
    _status = list.isCompleted
        ? ShoppingStatus.completed
        : ShoppingStatus.ready;
    notifyListeners();
  }
}
