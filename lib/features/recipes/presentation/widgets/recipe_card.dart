import 'package:flutter/material.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';

/// Representación visual reutilizable de una receta.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    required this.recipe,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final Recipe recipe;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onEdit,
        leading: const CircleAvatar(child: Icon(Icons.restaurant_menu)),
        title: Text(recipe.name),
        subtitle: Text(
          '${recipe.category} · ${recipe.baseServings} porciones · '
          '${recipe.ingredients.length} ingredientes',
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Opciones de receta',
          onSelected: (value) {
            if (value == 'edit') onEdit();
            if (value == 'delete') onDelete();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(value: 'delete', child: Text('Eliminar')),
          ],
        ),
      ),
    );
  }
}
