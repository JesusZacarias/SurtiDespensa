import 'package:flutter_test/flutter_test.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';

void main() {
  group('PlannedMeal', () {
    test('normaliza la fecha y reconoce una comida libre', () {
      final meal = PlannedMeal(
        id: 'meal-1',
        date: DateTime(2026, 10, 17, 18, 30),
        moment: MealMoment.dinner,
        displayName: 'Comer fuera',
        servings: 1,
        position: 0,
      );

      expect(meal.date, DateTime(2026, 10, 17));
      expect(meal.isFreeMeal, isTrue);
    });

    test('rechaza porciones iguales a cero', () {
      expect(
        () => PlannedMeal(
          id: 'meal-1',
          date: DateTime(2026, 10, 17),
          moment: MealMoment.lunch,
          recipeId: 'recipe-1',
          displayName: 'Mole',
          servings: 0,
          position: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
