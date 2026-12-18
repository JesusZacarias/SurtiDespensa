import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item_source.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';

enum ShoppingItemResolution {
  pending,
  purchased,
  inPantry,
  unavailable,
  notNeeded,
  carriedOver,
}

class ShoppingItem {
  ShoppingItem({
    required this.id,
    required String name,
    required String normalizedName,
    required this.quantity,
    required this.unit,
    required List<ShoppingItemSource> sources,
    this.isManual = false,
    this.inPantry = false,
    this.isPurchased = false,
    this.substitution,
    this.productType = ProductType.food,
    ShoppingItemResolution? resolution,
    DateTime? neededBy,
  }) : name = name.trim(),
       normalizedName = normalizedName.trim(),
       sources = List.unmodifiable(sources),
       resolution =
           resolution ??
           (isPurchased
               ? ShoppingItemResolution.purchased
               : inPantry
               ? ShoppingItemResolution.inPantry
               : ShoppingItemResolution.pending),
       neededBy = neededBy == null
           ? null
           : DateTime(neededBy.year, neededBy.month, neededBy.day) {
    if (id.trim().isEmpty || this.name.isEmpty || quantity <= 0) {
      throw ArgumentError('El artículo de compra contiene datos inválidos');
    }
  }

  final String id;
  final String name;
  final String normalizedName;
  final double quantity;
  final MeasurementUnit unit;
  final List<ShoppingItemSource> sources;
  final bool isManual;
  final bool inPantry;
  final bool isPurchased;
  final String? substitution;
  final ProductType productType;
  final ShoppingItemResolution resolution;
  final DateTime? neededBy;

  bool get isResolved => switch (resolution) {
    ShoppingItemResolution.purchased ||
    ShoppingItemResolution.inPantry ||
    ShoppingItemResolution.notNeeded ||
    ShoppingItemResolution.carriedOver => true,
    _ => false,
  };

  ShoppingItem copyWith({
    String? name,
    double? quantity,
    MeasurementUnit? unit,
    List<ShoppingItemSource>? sources,
    bool? isManual,
    bool? inPantry,
    bool? isPurchased,
    String? substitution,
    bool clearSubstitution = false,
    ProductType? productType,
    ShoppingItemResolution? resolution,
    DateTime? neededBy,
  }) {
    return ShoppingItem(
      id: id,
      name: name ?? this.name,
      normalizedName: normalizedName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      sources: sources ?? this.sources,
      isManual: isManual ?? this.isManual,
      inPantry: inPantry ?? this.inPantry,
      isPurchased: isPurchased ?? this.isPurchased,
      substitution: clearSubstitution
          ? null
          : substitution ?? this.substitution,
      productType: productType ?? this.productType,
      resolution: resolution ?? this.resolution,
      neededBy: neededBy ?? this.neededBy,
    );
  }
}
