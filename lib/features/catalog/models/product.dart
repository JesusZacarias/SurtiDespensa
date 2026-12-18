import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';

enum ProductType { food, household, personalCare, other }

extension ProductTypeLabel on ProductType {
  String get label => switch (this) {
    ProductType.food => 'Alimentos',
    ProductType.household => 'Hogar',
    ProductType.personalCare => 'Cuidado personal',
    ProductType.other => 'Otros',
  };
}

/// Nombre canónico reutilizable por recetas y compras manuales.
class Product {
  Product({
    required String id,
    required String name,
    required this.category,
    required this.type,
    required this.preferredUnit,
    this.isCustom = false,
  }) : id = id.trim(),
       name = name.trim().replaceAll(RegExp(r'\s+'), ' '),
       normalizedName = _normalize(name) {
    if (this.id.isEmpty || this.name.isEmpty || category.trim().isEmpty) {
      throw ArgumentError('El producto contiene datos incompletos');
    }
  }

  final String id;
  final String name;
  final String normalizedName;
  final String category;
  final ProductType type;
  final MeasurementUnit preferredUnit;
  final bool isCustom;

  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
