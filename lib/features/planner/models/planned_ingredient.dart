import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';

/// Cantidad de un ingrediente ajustada a las porciones de una comida planeada.
///
/// Este modelo no conoce widgets ni SQLite. La pantalla solo lo presenta, por
/// lo que el cálculo puede reutilizarse después desde una API o Supabase sin
/// duplicar reglas en el modal.
class PlannedIngredient {
  const PlannedIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final String name;
  final double quantity;
  final MeasurementUnit unit;
}
