import 'package:sqflite/sqflite.dart';
import 'package:surtidespensa/core/database/database_config.dart';
import 'package:surtidespensa/features/catalog/data/product_repository.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';

/// Catálogo local. La semilla no requiere internet y los personalizados se
/// sincronizarán después mediante un repositorio decorador para Supabase.
class SqliteProductRepository implements ProductRepository {
  SqliteProductRepository(this._appDatabase);

  final AppDatabase _appDatabase;
  bool _seeded = false;

  @override
  Future<List<Product>> search(String query, {ProductType? type}) async {
    await _ensureSeeded();
    final database = await _appDatabase.database;
    final clean = query.trim().toLowerCase();
    final rows = await database.query(
      'products',
      where: [
        'deleted_at IS NULL',
        if (clean.isNotEmpty) 'normalized_name LIKE ?',
        if (type != null) 'product_type = ?',
      ].join(' AND '),
      whereArgs: [
        if (clean.isNotEmpty) '%$clean%',
        if (type != null) type.name,
      ],
      orderBy: 'is_custom DESC, name COLLATE NOCASE',
      limit: 100,
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<Product> saveCustom(Product product) async {
    await _ensureSeeded();
    final database = await _appDatabase.database;
    final existing = await database.query(
      'products',
      where: 'normalized_name = ? AND deleted_at IS NULL',
      whereArgs: [product.normalizedName],
      limit: 1,
    );
    if (existing.isNotEmpty) return _fromRow(existing.single);
    await _insert(database, product);
    return product;
  }

  Future<void> _ensureSeeded() async {
    if (_seeded) return;
    final database = await _appDatabase.database;
    final count = Sqflite.firstIntValue(
      await database.rawQuery('SELECT COUNT(*) FROM products'),
    );
    if ((count ?? 0) == 0) {
      final batch = database.batch();
      for (final product in _seedProducts) {
        final now = DateTime.now().toUtc().toIso8601String();
        batch.insert('products', {
          'id': product.id,
          'name': product.name,
          'normalized_name': product.normalizedName,
          'category': product.category,
          'product_type': product.type.name,
          'preferred_unit': product.preferredUnit.name,
          'is_custom': product.isCustom ? 1 : 0,
          'created_at': now,
          'updated_at': now,
          'deleted_at': null,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
    }
    _seeded = true;
  }

  Future<void> _insert(DatabaseExecutor executor, Product product) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await executor.insert('products', {
      'id': product.id,
      'name': product.name,
      'normalized_name': product.normalizedName,
      'category': product.category,
      'product_type': product.type.name,
      'preferred_unit': product.preferredUnit.name,
      'is_custom': product.isCustom ? 1 : 0,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Product _fromRow(Map<String, Object?> row) => Product(
    id: row['id']! as String,
    name: row['name']! as String,
    category: row['category']! as String,
    type: ProductType.values.byName(row['product_type']! as String),
    preferredUnit: MeasurementUnit.values.byName(
      row['preferred_unit']! as String,
    ),
    isCustom: row['is_custom'] == 1,
  );
}

Product _seed(
  String id,
  String name,
  String category,
  ProductType type, [
  MeasurementUnit unit = MeasurementUnit.piece,
]) => Product(
  id: 'seed-$id',
  name: name,
  category: category,
  type: type,
  preferredUnit: unit,
);

final _seedProducts = <Product>[
  _seed('jitomate', 'Jitomate', 'Verduras', ProductType.food),
  _seed('tomate', 'Tomate verde', 'Verduras', ProductType.food),
  _seed('cebolla', 'Cebolla', 'Verduras', ProductType.food),
  _seed('ajo', 'Ajo', 'Verduras', ProductType.food),
  _seed('papa', 'Papa', 'Verduras', ProductType.food),
  _seed('zanahoria', 'Zanahoria', 'Verduras', ProductType.food),
  _seed('calabaza', 'Calabaza', 'Verduras', ProductType.food),
  _seed('chayote', 'Chayote', 'Verduras', ProductType.food),
  _seed('nopales', 'Nopales', 'Verduras', ProductType.food),
  _seed('lechuga', 'Lechuga', 'Verduras', ProductType.food),
  _seed('espinaca', 'Espinaca', 'Verduras', ProductType.food),
  _seed('brocoli', 'Brócoli', 'Verduras', ProductType.food),
  _seed('chile-serrano', 'Chile serrano', 'Chiles', ProductType.food),
  _seed('chile-jalapeno', 'Chile jalapeño', 'Chiles', ProductType.food),
  _seed('chile-guajillo', 'Chile guajillo', 'Chiles', ProductType.food),
  _seed('limon', 'Limón', 'Frutas', ProductType.food),
  _seed('platano', 'Plátano', 'Frutas', ProductType.food),
  _seed('manzana', 'Manzana', 'Frutas', ProductType.food),
  _seed('naranja', 'Naranja', 'Frutas', ProductType.food),
  _seed('aguacate', 'Aguacate', 'Frutas', ProductType.food),
  _seed('arroz', 'Arroz', 'Cereales', ProductType.food, MeasurementUnit.gram),
  _seed(
    'frijol',
    'Frijol',
    'Leguminosas',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed(
    'lenteja',
    'Lenteja',
    'Leguminosas',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed('pasta', 'Pasta', 'Cereales', ProductType.food, MeasurementUnit.gram),
  _seed('tortilla', 'Tortilla', 'Pan y tortilla', ProductType.food),
  _seed('pan', 'Pan', 'Pan y tortilla', ProductType.food),
  _seed('pollo', 'Pollo', 'Carnes', ProductType.food, MeasurementUnit.gram),
  _seed(
    'res',
    'Carne de res',
    'Carnes',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed(
    'cerdo',
    'Carne de cerdo',
    'Carnes',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed('atun', 'Atún', 'Pescados', ProductType.food),
  _seed('huevo', 'Huevo', 'Huevo y lácteos', ProductType.food),
  _seed(
    'leche',
    'Leche',
    'Huevo y lácteos',
    ProductType.food,
    MeasurementUnit.liter,
  ),
  _seed(
    'queso',
    'Queso',
    'Huevo y lácteos',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed(
    'crema',
    'Crema',
    'Huevo y lácteos',
    ProductType.food,
    MeasurementUnit.milliliter,
  ),
  _seed(
    'aceite',
    'Aceite',
    'Despensa',
    ProductType.food,
    MeasurementUnit.milliliter,
  ),
  _seed('sal', 'Sal', 'Especias', ProductType.food, MeasurementUnit.gram),
  _seed(
    'pimienta',
    'Pimienta',
    'Especias',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed('comino', 'Comino', 'Especias', ProductType.food, MeasurementUnit.gram),
  _seed(
    'oregano',
    'Orégano',
    'Especias',
    ProductType.food,
    MeasurementUnit.gram,
  ),
  _seed('azucar', 'Azúcar', 'Despensa', ProductType.food, MeasurementUnit.gram),
  _seed(
    'jabon-trastes',
    'Jabón para trastes',
    'Limpieza',
    ProductType.household,
  ),
  _seed(
    'detergente',
    'Detergente para ropa',
    'Limpieza',
    ProductType.household,
  ),
  _seed('suavizante', 'Suavizante', 'Limpieza', ProductType.household),
  _seed(
    'cloro',
    'Cloro',
    'Limpieza',
    ProductType.household,
    MeasurementUnit.liter,
  ),
  _seed('limpiador', 'Limpiador multiusos', 'Limpieza', ProductType.household),
  _seed('esponja', 'Esponja', 'Limpieza', ProductType.household),
  _seed('bolsas', 'Bolsas para basura', 'Limpieza', ProductType.household),
  _seed('papel-higienico', 'Papel higiénico', 'Papel', ProductType.household),
  _seed('servilletas', 'Servilletas', 'Papel', ProductType.household),
  _seed('papel-cocina', 'Toallas de papel', 'Papel', ProductType.household),
  _seed('focos', 'Focos', 'Hogar', ProductType.household),
  _seed('pilas', 'Pilas', 'Hogar', ProductType.household),
  _seed('pasta-dental', 'Pasta dental', 'Higiene', ProductType.personalCare),
  _seed(
    'cepillo-dental',
    'Cepillo dental',
    'Higiene',
    ProductType.personalCare,
  ),
  _seed(
    'jabon-corporal',
    'Jabón corporal',
    'Higiene',
    ProductType.personalCare,
  ),
  _seed('shampoo', 'Shampoo', 'Higiene', ProductType.personalCare),
  _seed('desodorante', 'Desodorante', 'Higiene', ProductType.personalCare),
  _seed(
    'papel-facial',
    'Pañuelos desechables',
    'Higiene',
    ProductType.personalCare,
  ),
];
