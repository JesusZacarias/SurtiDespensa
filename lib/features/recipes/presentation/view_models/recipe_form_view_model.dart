import 'package:flutter/foundation.dart';
import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/catalog/data/product_repository.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';

enum RecipeFormStatus { idle, saving, success, failure }

class RecipeFormViewModel extends ChangeNotifier {
  RecipeFormViewModel(this._repository, [this._productRepository]);

  final RecipeRepository _repository;
  final ProductRepository? _productRepository;

  List<Product> _products = const [];
  List<Product> get products => _products;

  Future<void> loadCatalog() async {
    _products =
        await _productRepository?.search('', type: ProductType.food) ??
        const [];
    notifyListeners();
  }

  RecipeFormStatus _status = RecipeFormStatus.idle;
  RecipeFormStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<bool> saveRecipe(Recipe recipe) async {
    _status = RecipeFormStatus.saving;
    _errorMessage = null;
    notifyListeners();

    try {
      // Los nombres escritos que no existían se vuelven productos personales.
      // Guardarlos aquí mantiene el formulario simple y los vuelve sugerencias
      // para la siguiente receta.
      if (_productRepository != null) {
        for (final item in recipe.ingredients) {
          final ingredient = item.ingredient;
          await _productRepository.saveCustom(
            Product(
              id: ingredient.id,
              name: ingredient.name,
              category: 'Personalizados',
              type: ProductType.food,
              preferredUnit: item.unit,
              isCustom: true,
            ),
          );
        }
      }
      await _repository.save(recipe);
      _status = RecipeFormStatus.success;
      notifyListeners();
      return true;
    } on Object {
      _status = RecipeFormStatus.failure;
      _errorMessage = 'No fue posible guardar la receta.';
      notifyListeners();
      return false;
    }
  }
}
