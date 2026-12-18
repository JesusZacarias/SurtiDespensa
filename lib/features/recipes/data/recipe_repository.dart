import 'package:surtidespensa/features/recipes/models/recipe.dart';

/// Contrato de almacenamiento de recetas.
///
/// Presentation depende de este contrato y no de SQLite. Cuando se agregue
/// Supabase, un repositorio sincronizado podrá combinar el origen local y el
/// remoto sin modificar pantallas ni ViewModels.
abstract interface class RecipeRepository {
  Future<List<Recipe>> getAll();

  Future<Recipe?> getById(String id);

  Future<void> save(Recipe recipe);

  Future<void> deleteById(String id);
}
