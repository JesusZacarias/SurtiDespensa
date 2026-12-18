import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';

/// Implementación rápida y determinista usada por pruebas automatizadas.
class InMemoryRecipeRepository implements RecipeRepository {
  InMemoryRecipeRepository({List<Recipe> initialRecipes = const []})
    : _recipes = {for (final recipe in initialRecipes) recipe.id: recipe};

  final Map<String, Recipe> _recipes;

  @override
  Future<void> deleteById(String id) async => _recipes.remove(id);

  @override
  Future<List<Recipe>> getAll() async => List.unmodifiable(_recipes.values);

  @override
  Future<Recipe?> getById(String id) async => _recipes[id];

  @override
  Future<void> save(Recipe recipe) async {
    _recipes[recipe.id] = recipe;
  }
}
