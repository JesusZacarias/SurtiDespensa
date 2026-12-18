import 'package:flutter_test/flutter_test.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/recipes/models/ingredient.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/recipes/models/quantity.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/recipe_ingredient.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list_generator.dart';

void main() {
  test('escala, consolida y explica la procedencia de una cantidad', () {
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
    final monday = DateTime(2026, 10, 19);
    final meals = [
      PlannedMeal(
        id: 'meal-1',
        date: monday,
        moment: MealMoment.lunch,
        recipeId: mole.id,
        displayName: mole.name,
        servings: 4,
        position: 0,
      ),
      PlannedMeal(
        id: 'meal-2',
        date: monday,
        moment: MealMoment.dinner,
        recipeId: picadillo.id,
        displayName: picadillo.name,
        servings: 2,
        position: 1,
      ),
    ];

    final list = ShoppingListGenerator().generate(
      weekStart: monday,
      meals: meals,
      recipes: [mole, picadillo],
    );

    final item = list.items.single;
    expect(item.name, 'Jitomate');
    expect(item.quantity, 5); // Mole aporta 4 y picadillo aporta 1.
    expect(item.sources, hasLength(2));
    expect(item.sources.map((source) => source.recipeName), {
      'Mole',
      'Picadillo',
    });
  });

  test('no genera productos para una comida libre', () {
    final meal = PlannedMeal(
      id: 'meal-1',
      date: DateTime(2026, 10, 19),
      moment: MealMoment.lunch,
      displayName: 'Comer fuera',
      servings: 1,
      position: 0,
    );

    final list = ShoppingListGenerator().generate(
      weekStart: meal.date,
      meals: [meal],
      recipes: const [],
    );

    expect(list.items, isEmpty);
  });
}
