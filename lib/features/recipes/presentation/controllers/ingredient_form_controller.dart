import 'package:flutter/material.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';

/// Estado editable de una fila de ingrediente.
///
/// Vive en `presentation` porque contiene TextEditingController, una clase de
/// Flutter que nunca debe entrar en los modelos del negocio ni en SQLite.
class IngredientFormController {
  IngredientFormController({
    this.ingredientId,
    String name = '',
    String quantity = '',
    this.unit = MeasurementUnit.piece,
  }) : nameController = TextEditingController(text: name),
       quantityController = TextEditingController(text: quantity);

  /// Conserva el id durante una edición. Si es null, el formulario generará
  /// un UUID al guardar el ingrediente por primera vez.
  String? ingredientId;
  final TextEditingController nameController;
  final TextEditingController quantityController;
  final FocusNode nameFocusNode = FocusNode();
  MeasurementUnit unit;

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    nameFocusNode.dispose();
  }
}
