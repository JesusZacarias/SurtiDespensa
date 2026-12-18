import 'package:sqflite/sqflite.dart';
import 'package:surtidespensa/core/database/database_config.dart';
import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/ingredient.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/recipes/models/quantity.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/recipe_ingredient.dart';

/// Convierte modelos de recetas a filas SQLite y viceversa.
///
/// Un futuro `SyncRecipeRepository` deberá envolver este repositorio: primero
/// confirma el cambio local y después lo coloca en una cola para Supabase.
class SqliteRecipeRepository implements RecipeRepository {
  SqliteRecipeRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<Recipe>> getAll() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'recipes',
      where: 'deleted_at IS NULL',
      orderBy: 'name COLLATE NOCASE',
    );
    final recipes = <Recipe>[];
    for (final row in rows) {
      recipes.add(await _readRecipe(database, row));
    }
    return List.unmodifiable(recipes);
  }

  @override
  Future<Recipe?> getById(String id) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'recipes',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _readRecipe(database, rows.single);
  }

  @override
  Future<void> save(Recipe recipe) async {
    final database = await _appDatabase.database;
    await database.transaction((transaction) async {
      final now = DateTime.now().toUtc().toIso8601String();
      final previous = await transaction.query(
        'recipes',
        columns: ['created_at'],
        where: 'id = ?',
        whereArgs: [recipe.id],
        limit: 1,
      );
      final values = <String, Object?>{
        'name': recipe.name,
        'category': recipe.category,
        'base_servings': recipe.baseServings,
        'updated_at': now,
        'deleted_at': null,
      };
      if (previous.isEmpty) {
        await transaction.insert('recipes', {
          'id': recipe.id,
          ...values,
          'created_at': now,
        });
      } else {
        // UPDATE conserva la fila y sus referencias. REPLACE haría internamente
        // DELETE + INSERT y podría separar comidas ya planeadas de la receta.
        await transaction.update(
          'recipes',
          values,
          where: 'id = ?',
          whereArgs: [recipe.id],
        );
      }

      await transaction.delete(
        'recipe_ingredients',
        where: 'recipe_id = ?',
        whereArgs: [recipe.id],
      );
      for (var index = 0; index < recipe.ingredients.length; index++) {
        final recipeIngredient = recipe.ingredients[index];
        final ingredientId = await _upsertIngredient(
          transaction,
          recipeIngredient.ingredient,
          now,
        );
        await transaction.insert('recipe_ingredients', {
          'recipe_id': recipe.id,
          'ingredient_id': ingredientId,
          'quantity': recipeIngredient.quantity.value,
          'unit': recipeIngredient.unit.name,
          'position': index,
        });
      }
    });
  }

  @override
  Future<void> deleteById(String id) async {
    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    // El borrado lógico permitirá enviar esta eliminación a Supabase incluso
    // si ocurrió mientras el dispositivo estaba desconectado.
    await database.update(
      'recipes',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String> _upsertIngredient(
    Transaction transaction,
    Ingredient ingredient,
    String now,
  ) async {
    final existing = await transaction.query(
      'ingredients',
      columns: ['id'],
      where: 'normalized_name = ?',
      whereArgs: [ingredient.normalizedName],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final id = existing.single['id']! as String;
      await transaction.update(
        'ingredients',
        {'name': ingredient.name, 'updated_at': now, 'deleted_at': null},
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }
    await transaction.insert('ingredients', {
      'id': ingredient.id,
      'name': ingredient.name,
      'normalized_name': ingredient.normalizedName,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });
    return ingredient.id;
  }

  Future<Recipe> _readRecipe(
    DatabaseExecutor database,
    Map<String, Object?> recipeRow,
  ) async {
    final ingredientRows = await database.rawQuery(
      '''
        SELECT i.id, i.name, ri.quantity, ri.unit
        FROM recipe_ingredients ri
        INNER JOIN ingredients i ON i.id = ri.ingredient_id
        WHERE ri.recipe_id = ? AND i.deleted_at IS NULL
        ORDER BY ri.position
      ''',
      [recipeRow['id']],
    );
    return Recipe(
      id: recipeRow['id']! as String,
      name: recipeRow['name']! as String,
      category: recipeRow['category']! as String,
      baseServings: recipeRow['base_servings']! as int,
      ingredients: ingredientRows.map((row) {
        return RecipeIngredient(
          ingredient: Ingredient(
            id: row['id']! as String,
            name: row['name']! as String,
          ),
          quantity: Quantity((row['quantity']! as num).toDouble()),
          unit: MeasurementUnit.values.byName(row['unit']! as String),
        );
      }).toList(),
    );
  }
}
