import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:surtidespensa/features/recipes/models/ingredient.dart';
import 'package:surtidespensa/features/recipes/models/quantity.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/models/recipe_ingredient.dart';
import 'package:surtidespensa/features/recipes/presentation/view_models/recipe_form_view_model.dart';
import 'package:surtidespensa/app/theme/app_colors.dart';
import 'package:surtidespensa/core/presentation/widgets/app_bottom_action_button.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/recipes/presentation/controllers/ingredient_form_controller.dart';
import 'package:surtidespensa/features/recipes/presentation/widgets/recipe_form/recipe_basic_information_section.dart';
import 'package:surtidespensa/features/recipes/presentation/widgets/recipe_form/recipe_ingredients_section.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';

/// Coordina el estado visual y el ciclo de vida del formulario.
///
/// La implementación original concentraba estilos, filas y secciones aquí.
/// Se separaron en widgets para que esta clase solo ensamble la pantalla y
/// administre los controllers que necesitan `dispose`.
class RecipeFormScreen extends StatefulWidget {
  static const name = 'recipe-form';

  const RecipeFormScreen({this.recipe, super.key});

  /// Si existe una receta, el mismo formulario trabaja en modo edición.
  final Recipe? recipe;

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController(text: 'General');
  final _ingredientControllers = <IngredientFormController>[];

  int _baseServings = 3;

  @override
  void initState() {
    super.initState();
    final recipe = widget.recipe;
    if (recipe == null) {
      // Iniciamos con una fila vacía, no con ingredientes ficticios.
      _ingredientControllers.add(IngredientFormController());
      return;
    }

    _nameController.text = recipe.name;
    _categoryController.text = recipe.category;
    _baseServings = recipe.baseServings;
    _ingredientControllers.addAll(
      recipe.ingredients.map((recipeIngredient) {
        return IngredientFormController(
          ingredientId: recipeIngredient.ingredient.id,
          name: recipeIngredient.ingredient.name,
          quantity: _formatQuantity(recipeIngredient.quantity.value),
          unit: recipeIngredient.unit,
        );
      }),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    for (final controller in _ingredientControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _incrementServings() {
    setState(() => _baseServings++);
  }

  void _decrementServings() {
    if (_baseServings <= 1) return;
    setState(() => _baseServings--);
  }

  void _addIngredient() {
    setState(() => _ingredientControllers.add(IngredientFormController()));
  }

  void _deleteIngredient(int index) {
    final removedController = _ingredientControllers[index];
    setState(() => _ingredientControllers.removeAt(index));
    removedController.dispose();
  }

  void _changeIngredientUnit(int index, MeasurementUnit unit) {
    // La unidad cambia dentro del estado local del formulario. No hace falta
    // redibujar toda la pantalla porque el Dropdown ya muestra la selección.
    _ingredientControllers[index].unit = unit;
  }

  void _selectProduct(int index, Product product) {
    final controller = _ingredientControllers[index];
    setState(() {
      controller.ingredientId = product.id;
      controller.nameController.text = product.name;
      controller.unit = product.preferredUnit;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) return;
    const uuid = Uuid();

    final ingredients = _ingredientControllers.map((controller) {
      final ingredient = Ingredient(
        id: controller.ingredientId ?? uuid.v4(),
        name: controller.nameController.text,
      );

      return RecipeIngredient(
        ingredient: ingredient,
        quantity: Quantity(
          double.parse(controller.quantityController.text.trim()),
        ),
        unit: controller.unit,
      );
    }).toList();

    final recipe = Recipe(
      id: widget.recipe?.id ?? uuid.v4(),
      name: _nameController.text,
      category: _categoryController.text,
      baseServings: _baseServings,
      ingredients: ingredients,
    );

    final wasSaved = await context.read<RecipeFormViewModel>().saveRecipe(
      recipe,
    );

    if (!mounted) return;
    if (wasSaved) {
      context.pop(true);
      return;
    }
    final message = context.read<RecipeFormViewModel>().errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message ?? 'No fue posible guardar la receta.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formViewModel = context.watch<RecipeFormViewModel>();
    final isSaving = formViewModel.status == RecipeFormStatus.saving;
    return Scaffold(
      appBar: _buildAppBar(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            children: [
              RecipeBasicInformationSection(
                nameController: _nameController,
                categoryController: _categoryController,
                baseServings: _baseServings,
                onIncrementServings: _incrementServings,
                onDecrementServings: _decrementServings,
              ),
              const SizedBox(height: 12),
              RecipeIngredientsSection(
                ingredients: _ingredientControllers,
                onAdd: _addIngredient,
                onDelete: _deleteIngredient,
                onUnitChanged: _changeIngredientUnit,
                products: formViewModel.products,
                onProductSelected: _selectProduct,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomActionButton(
        label: isSaving ? 'Guardando…' : 'Guardar receta',
        onPressed: isSaving ? null : _submit,
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      toolbarHeight: 78,
      elevation: 1,
      shadowColor: Colors.black26,
      leadingWidth: 72,
      leading: Padding(
        padding: const EdgeInsets.only(left: 14),
        child: IconButton(
          onPressed: context.pop,
          icon: const Icon(Icons.arrow_back, size: 30),
        ),
      ),
      titleSpacing: 0,
      title: Text(
        widget.recipe == null ? 'Nueva receta' : 'Editar receta',
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
    );
  }

  static String _formatQuantity(double value) {
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toString();
  }
}
