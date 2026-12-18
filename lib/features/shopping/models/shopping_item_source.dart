/// Explica qué receta aportó una parte de la cantidad consolidada.
class ShoppingItemSource {
  const ShoppingItemSource({
    required this.id,
    required this.recipeName,
    required this.quantity,
    this.recipeId,
    this.neededOn,
  });

  final String id;
  final String? recipeId;
  final String recipeName;
  final double quantity;
  final DateTime? neededOn;
}
