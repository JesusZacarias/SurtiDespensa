import 'package:flutter_test/flutter_test.dart';
import 'package:surtidespensa/features/planner/data/in_memory_planner_repository.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/presentation/view_models/planner_view_model.dart';
import 'package:surtidespensa/features/recipes/data/in_memory_recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/ingredient.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/recipes/models/quantity.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/recipe_ingredient.dart';
import 'package:surtidespensa/features/shopping/data/in_memory_shopping_repository.dart';

void main() {
  late Recipe recipe;

  setUp(() {
    recipe = Recipe(
      id: 'recipe-1',
      name: 'Mole',
      baseServings: 3,
      ingredients: [
        RecipeIngredient(
          ingredient: Ingredient(id: 'ingredient-1', name: 'Jitomate'),
          quantity: Quantity(2),
          unit: MeasurementUnit.piece,
        ),
      ],
    );
  });

  test('crea un periodo flexible, agrega y mueve una receta', () async {
    final viewModel = PlannerViewModel(
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(initialRecipes: [recipe]),
      InMemoryShoppingRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    final start = DateTime(2026, 10, 28); // miércoles
    expect(
      await viewModel.createPlan(start, start.add(const Duration(days: 6))),
      isTrue,
    );

    await viewModel.addRecipe(
      recipe: recipe,
      date: viewModel.days.first,
      moment: MealMoment.lunch,
      servings: 9, // se ignora: la receta define sus porciones.
    );
    final created = viewModel.meals.single;
    await viewModel.moveMeal(created, viewModel.days[1]);

    expect(viewModel.mealsFor(start), isEmpty);
    expect(viewModel.mealsFor(viewModel.days[1]).single.displayName, 'Mole');
    expect(viewModel.meals.single.servings, recipe.baseServings);
  });

  test('genera la compra con la cantidad base y la fecha necesaria', () async {
    final shoppingRepository = InMemoryShoppingRepository();
    final viewModel = PlannerViewModel(
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(initialRecipes: [recipe]),
      shoppingRepository,
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    final start = DateTime(2026, 10, 28);
    await viewModel.createPlan(start, start.add(const Duration(days: 4)));
    await viewModel.addRecipe(
      recipe: recipe,
      date: viewModel.days[2],
      moment: MealMoment.lunch,
    );

    expect(await viewModel.finalizePlan(), isTrue);
    final list = await shoppingRepository.getForPlan(viewModel.plan!.id);

    expect(list, isNotNull);
    expect(list!.items.single.quantity, 2);
    expect(list.items.single.neededBy, viewModel.days[2]);
    expect(list.startDate, start);
    expect(list.endDate, start.add(const Duration(days: 4)));
  });

  test('impide crear un segundo plan mientras exista uno abierto', () async {
    final viewModel = PlannerViewModel(
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(initialRecipes: [recipe]),
      InMemoryShoppingRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    final today = DateTime(2026, 10, 25);

    expect(await viewModel.createPlan(today, today), isTrue);
    expect(
      await viewModel.createPlan(
        today.add(const Duration(days: 1)),
        today.add(const Duration(days: 2)),
      ),
      isFalse,
    );
    expect(viewModel.errorMessage, contains('Concluye'));
  });
}
