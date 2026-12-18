import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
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
import 'package:surtidespensa/features/shopping/presentation/screens/shopping_screen.dart';
import 'package:surtidespensa/features/shopping/presentation/view_models/shopping_view_model.dart';

void main() {
  testWidgets('oculta los productos después de finalizar la compra', (
    tester,
  ) async {
    final viewModel = ShoppingViewModel(
      InMemoryShoppingRepository(),
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.addManualItem(
      name: 'Servilletas',
      quantity: 1,
      unit: MeasurementUnit.piece,
    );
    await viewModel.complete(decision: PendingItemsDecision.notNeeded);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: ShoppingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('quedaron guardados en el historial'),
      findsOneWidget,
    );
    expect(find.text('Servilletas'), findsNothing);
  });

  testWidgets('abre las comidas ajustables desde la compra activa', (
    tester,
  ) async {
    final weekStart = DateOnly.weekStart(DateTime.now());
    final recipe = Recipe(
      id: 'recipe-1',
      name: 'Mole',
      baseServings: 2,
      ingredients: [
        RecipeIngredient(
          ingredient: Ingredient(id: 'ingredient-1', name: 'Jitomate'),
          quantity: Quantity(2),
          unit: MeasurementUnit.piece,
        ),
      ],
    );
    final meal = PlannedMeal(
      id: 'meal-1',
      date: weekStart,
      moment: MealMoment.lunch,
      recipeId: recipe.id,
      displayName: recipe.name,
      servings: 2,
      position: 0,
    );
    final viewModel = ShoppingViewModel(
      InMemoryShoppingRepository(),
      InMemoryPlannerRepository(initialMeals: [meal]),
      InMemoryRecipeRepository(initialRecipes: [recipe]),
      initialWeekStart: weekStart,
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.generate();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: ShoppingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustar comidas (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Comidas de la semana'), findsOneWidget);
    expect(find.text('Mole'), findsOneWidget);
  });

  testWidgets('guarda una sustitución solo para la compra activa', (
    tester,
  ) async {
    final weekStart = DateOnly.weekStart(DateTime.now());
    final recipe = Recipe(
      id: 'recipe-1',
      name: 'Mole',
      baseServings: 2,
      ingredients: [
        RecipeIngredient(
          ingredient: Ingredient(id: 'ingredient-1', name: 'Jitomate'),
          quantity: Quantity(2),
          unit: MeasurementUnit.piece,
        ),
      ],
    );
    final meal = PlannedMeal(
      id: 'meal-1',
      date: weekStart,
      moment: MealMoment.lunch,
      recipeId: recipe.id,
      displayName: recipe.name,
      servings: 2,
      position: 0,
    );
    final viewModel = ShoppingViewModel(
      InMemoryShoppingRepository(),
      InMemoryPlannerRepository(initialMeals: [meal]),
      InMemoryRecipeRepository(initialRecipes: [recipe]),
      initialWeekStart: weekStart,
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.generate();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: ShoppingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sustituir'));
    await tester.pumpAndSettle();
    expect(
      find.text('Este cambio no modifica la receta ni las compras anteriores.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextFormField), 'Chile poblano');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(viewModel.list!.items.single.substitution, 'Chile poblano');
    expect(find.text('Sustituir por: Chile poblano'), findsOneWidget);
  });

  testWidgets('agrega un producto manual después de cerrar el diálogo', (
    tester,
  ) async {
    final viewModel = ShoppingViewModel(
      InMemoryShoppingRepository(),
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.generate();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: ShoppingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Producto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Servilletas');
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(viewModel.list!.items.single.name, 'Servilletas');
    expect(find.text('Servilletas'), findsOneWidget);
  });
}
