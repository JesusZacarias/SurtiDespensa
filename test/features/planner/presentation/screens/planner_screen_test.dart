import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/features/planner/data/in_memory_planner_repository.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/planner/presentation/screens/planner_screen.dart';
import 'package:surtidespensa/features/planner/presentation/view_models/planner_view_model.dart';
import 'package:surtidespensa/features/recipes/data/in_memory_recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/ingredient.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/recipes/models/quantity.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/recipe_ingredient.dart';
import 'package:surtidespensa/features/shopping/data/in_memory_shopping_repository.dart';

void main() {
  testWidgets('presenta comidas arrastrables y días como destinos', (
    tester,
  ) async {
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
    final viewModel = PlannerViewModel(
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(initialRecipes: [recipe]),
      InMemoryShoppingRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.createPlan(DateTime(2026, 10, 25), DateTime(2026, 10, 31));
    await viewModel.addRecipe(
      recipe: recipe,
      date: viewModel.days.first,
      moment: MealMoment.lunch,
      servings: 2,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: PlannerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mole'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is LongPressDraggable<PlannedMeal>,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((widget) => widget is DragTarget<PlannedMeal>),
      // ListView construye solo los días visibles; al desplazarse crea el resto.
      findsWidgets,
    );
    expect(find.textContaining('Mantén presionada'), findsOneWidget);
    expect(find.text('Finalizar plan'), findsOneWidget);

    await tester.tap(find.text('Mole'));
    await tester.pumpAndSettle();

    expect(find.text('Ingredientes para esta comida'), findsOneWidget);
    expect(find.text('Jitomate'), findsOneWidget);
    expect(find.text('2 piezas'), findsOneWidget);
  });

  testWidgets('agrega una comida libre después de cerrar el formulario', (
    tester,
  ) async {
    final plannerRepository = InMemoryPlannerRepository();
    final viewModel = PlannerViewModel(
      plannerRepository,
      InMemoryRecipeRepository(),
      InMemoryShoppingRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    await viewModel.createPlan(DateTime(2026, 10, 25), DateTime(2026, 10, 31));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: PlannerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Comer fuera');
    await tester.tap(find.text('Agregar al plan'));
    await tester.pumpAndSettle();

    // Esta expectativa captura la regresión que producía la pantalla roja con
    // `_dependents.isEmpty` al recargar el plan antes de cerrar el bottom sheet.
    expect(tester.takeException(), isNull);
    expect(viewModel.meals, hasLength(1));
    expect(viewModel.meals.single.displayName, 'Comer fuera');
    expect(viewModel.meals.single.isFreeMeal, isTrue);
    expect(find.text('Comer fuera'), findsOneWidget);
    expect(find.text('Sin ingredientes para comprar'), findsOneWidget);
  });

  testWidgets('solicita crear un periodo cuando no hay plan abierto', (
    tester,
  ) async {
    final viewModel = PlannerViewModel(
      InMemoryPlannerRepository(),
      InMemoryRecipeRepository(),
      InMemoryShoppingRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: PlannerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Crea tu siguiente plan'), findsOneWidget);
    expect(find.text('Crear plan'), findsOneWidget);
  });
}
