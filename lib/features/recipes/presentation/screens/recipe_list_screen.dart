import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/features/recipes/presentation/screens/recipe_form_screen.dart';
import 'package:surtidespensa/features/recipes/presentation/view_models/recipe_list_view_model.dart';
import 'package:surtidespensa/features/recipes/presentation/widgets/recipe_card.dart';

/// Pantalla que observa el ViewModel y dibuja su estado.
class RecipeListScreen extends StatelessWidget {
  const RecipeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RecipeListViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Mis recetas')),
      body: _RecipeListBody(viewModel: viewModel),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final wasSaved = await context.pushNamed<bool>(RecipeFormScreen.name);
          if (wasSaved == true && context.mounted) {
            await context.read<RecipeListViewModel>().load();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _RecipeListBody extends StatelessWidget {
  const _RecipeListBody({required this.viewModel});

  final RecipeListViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return switch (viewModel.status) {
      RecipeListStatus.initial || RecipeListStatus.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      RecipeListStatus.failure => Center(
        child: Text(viewModel.errorMessage ?? 'Ocurrió un error.'),
      ),
      RecipeListStatus.success when viewModel.recipes.isEmpty => const Center(
        child: Text('Todavía no tienes recetas.'),
      ),
      RecipeListStatus.success => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: viewModel.recipes.length,
        itemBuilder: (context, index) {
          final recipe = viewModel.recipes[index];
          return RecipeCard(
            recipe: recipe,
            onEdit: () async {
              final wasSaved = await context.pushNamed<bool>(
                RecipeFormScreen.name,
                extra: recipe,
              );
              if (wasSaved == true && context.mounted) {
                await context.read<RecipeListViewModel>().load();
              }
            },
            onDelete: () => _confirmDelete(context, recipe.id, recipe.name),
          );
        },
      ),
    };
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String recipeId,
    String recipeName,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar receta'),
        content: Text('¿Quieres eliminar “$recipeName”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted) return;
    final deleted = await context.read<RecipeListViewModel>().deleteRecipe(
      recipeId,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(deleted ? 'Receta eliminada' : 'No se pudo eliminar'),
      ),
    );
  }
}
