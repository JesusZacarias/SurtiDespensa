import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/serving_scale.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item_source.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';
import 'package:uuid/uuid.dart';

/// Aplica la regla central: escalar, consolidar y conservar procedencia.
class ShoppingListGenerator {
  final Uuid _uuid = const Uuid();
  final ServingScale _servingScale = const ServingScale();

  ShoppingList generate({
    required DateTime weekStart,
    required List<PlannedMeal> meals,
    required List<Recipe> recipes,
    ShoppingList? previous,
    String? planId,
    DateTime? endDate,
  }) {
    final recipesById = {for (final recipe in recipes) recipe.id: recipe};
    final previousByKey = {
      for (final item in previous?.items ?? const <ShoppingItem>[])
        _key(item.normalizedName, item.unit.name): item,
    };
    final generated = <String, ShoppingItem>{};

    for (final meal in meals.where((meal) => !meal.isFreeMeal)) {
      final recipe = recipesById[meal.recipeId];
      if (recipe == null) continue;
      final factor = _servingScale.factor(
        baseServings: recipe.baseServings,
        desiredServings: meal.servings,
      );
      for (final recipeIngredient in recipe.ingredients) {
        final ingredient = recipeIngredient.ingredient;
        final quantity = recipeIngredient.quantity.value * factor;
        final key = _key(ingredient.normalizedName, recipeIngredient.unit.name);
        final source = ShoppingItemSource(
          id: _uuid.v4(),
          recipeId: recipe.id,
          recipeName: recipe.name,
          quantity: quantity,
          neededOn: meal.date,
        );
        final current = generated[key];
        final previousItem = previousByKey[key];
        generated[key] = ShoppingItem(
          id: current?.id ?? previousItem?.id ?? _uuid.v4(),
          name: ingredient.name,
          normalizedName: ingredient.normalizedName,
          quantity: (current?.quantity ?? 0) + quantity,
          unit: recipeIngredient.unit,
          sources: [...?current?.sources, source],
          inPantry: previousItem?.inPantry ?? false,
          isPurchased: previousItem?.isPurchased ?? false,
          substitution: previousItem?.substitution,
          productType: previousItem?.productType ?? ProductType.food,
          resolution: previousItem?.resolution,
          neededBy: _earliest(current?.neededBy, meal.date),
        );
      }
    }

    // Los elementos escritos por el usuario no dependen del plan y sobreviven
    // cuando la lista se vuelve a generar.
    for (final item
        in previous?.items.where((item) => item.isManual) ??
            const <ShoppingItem>[]) {
      generated['manual:${item.id}'] = item;
    }

    final items = generated.values.toList()
      ..sort((left, right) => left.name.compareTo(right.name));
    return ShoppingList(
      id: previous?.id ?? _uuid.v4(),
      weekStart: weekStart,
      endDate: endDate,
      planId: planId,
      items: items,
    );
  }

  static String _key(String normalizedName, String unit) =>
      '$normalizedName:$unit';

  static DateTime _earliest(DateTime? current, DateTime candidate) {
    if (current == null || candidate.isBefore(current)) return candidate;
    return current;
  }
}
