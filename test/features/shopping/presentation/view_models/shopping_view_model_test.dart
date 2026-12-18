import 'package:flutter_test/flutter_test.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/data/in_memory_planner_repository.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/recipes/data/in_memory_recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/ingredient.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/recipes/models/quantity.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/recipe_ingredient.dart';
import 'package:surtidespensa/features/shopping/data/in_memory_shopping_repository.dart';
import 'package:surtidespensa/features/shopping/presentation/view_models/shopping_view_model.dart';

void main() {
  test('retira una comida y recalcula solo su aportación', () async {
    final weekStart = DateOnly.weekStart(DateTime.now());
    final jitomate = Ingredient(id: 'ingredient-1', name: 'Jitomate');
    final mole = Recipe(
      id: 'recipe-1',
      name: 'Mole',
      baseServings: 2,
      ingredients: [
        RecipeIngredient(
          ingredient: jitomate,
          quantity: Quantity(2),
          unit: MeasurementUnit.piece,
        ),
      ],
    );
    final picadillo = Recipe(
      id: 'recipe-2',
      name: 'Picadillo',
      baseServings: 2,
      ingredients: [
        RecipeIngredient(
          ingredient: jitomate,
          quantity: Quantity(1),
          unit: MeasurementUnit.piece,
        ),
      ],
    );
    final moleMeal = PlannedMeal(
      id: 'meal-1',
      date: weekStart,
      moment: MealMoment.lunch,
      recipeId: mole.id,
      displayName: mole.name,
      servings: 2,
      position: 0,
    );
    final picadilloMeal = PlannedMeal(
      id: 'meal-2',
      date: weekStart.add(const Duration(days: 1)),
      moment: MealMoment.lunch,
      recipeId: picadillo.id,
      displayName: picadillo.name,
      servings: 2,
      position: 0,
    );
    final plannerRepository = InMemoryPlannerRepository(
      initialMeals: [moleMeal, picadilloMeal],
    );
    final shoppingRepository = InMemoryShoppingRepository();
    final viewModel = ShoppingViewModel(
      shoppingRepository,
      plannerRepository,
      InMemoryRecipeRepository(initialRecipes: [mole, picadillo]),
      initialWeekStart: weekStart,
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.generate();

    expect(viewModel.list!.items.single.quantity, 3);

    final succeeded = await viewModel.removeMeal(moleMeal);

    expect(succeeded, isTrue);
    expect(viewModel.meals.map((meal) => meal.displayName), ['Picadillo']);
    expect(viewModel.list!.items.single.quantity, 1);
    expect(viewModel.list!.items.single.sources.single.recipeName, 'Picadillo');
  });

  test(
    'al finalizar conserva el historial pero cierra la lista activa',
    () async {
      final weekStart = DateOnly.weekStart(DateTime.now());
      final viewModel = ShoppingViewModel(
        InMemoryShoppingRepository(),
        InMemoryPlannerRepository(),
        InMemoryRecipeRepository(),
        initialWeekStart: weekStart,
      );
      addTearDown(viewModel.dispose);
      await viewModel.load();
      await viewModel.addManualItem(
        name: 'Servilletas',
        quantity: 1,
        unit: MeasurementUnit.piece,
      );

      await viewModel.complete(decision: PendingItemsDecision.carryOver);

      expect(viewModel.status, ShoppingStatus.completed);
      expect(viewModel.list!.isCompleted, isTrue);
    },
  );

  test('no cierra con pendientes hasta que el usuario decida', () async {
    final viewModel = ShoppingViewModel(
      InMemoryShoppingRepository(),
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.addManualItem(
      name: 'Papel higiénico',
      quantity: 1,
      unit: MeasurementUnit.piece,
    );

    expect(await viewModel.complete(), isFalse);
    expect(viewModel.status, ShoppingStatus.ready);
    expect(
      await viewModel.complete(decision: PendingItemsDecision.carryOver),
      isTrue,
    );
  });
}
