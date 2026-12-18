import 'package:sqflite/sqflite.dart';
import 'package:surtidespensa/core/database/database_config.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item_source.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';

class SqliteShoppingRepository implements ShoppingRepository {
  SqliteShoppingRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<ShoppingList?> getForPlan(String planId) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'shopping_lists',
      where: 'plan_id = ?',
      whereArgs: [planId],
      limit: 1,
    );
    return rows.isEmpty ? null : _readList(database, rows.single);
  }

  @override
  Future<List<ShoppingItem>> getCarryOverItems() async {
    final database = await _appDatabase.database;
    final rows = await database.rawQuery(
      '''
      SELECT si.* FROM shopping_items si
      INNER JOIN shopping_lists sl ON sl.id = si.shopping_list_id
      WHERE sl.id = (
        SELECT id FROM shopping_lists
        WHERE status = ? ORDER BY completed_at DESC LIMIT 1
      ) AND si.resolution = ?
      ORDER BY si.position
    ''',
      [
        ShoppingListStatus.completed.name,
        ShoppingItemResolution.carriedOver.name,
      ],
    );
    final items = <ShoppingItem>[];
    for (final row in rows) {
      items.add(await _readItem(database, row));
    }
    return items;
  }

  @override
  Future<ShoppingList?> getForWeek(DateTime weekStart) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'shopping_lists',
      where: 'week_start = ?',
      whereArgs: [DateOnly.encode(DateOnly.weekStart(weekStart))],
      limit: 1,
    );
    return rows.isEmpty ? null : _readList(database, rows.single);
  }

  @override
  Future<List<ShoppingList>> getCompleted() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'shopping_lists',
      where: 'status = ?',
      whereArgs: [ShoppingListStatus.completed.name],
      orderBy: 'completed_at DESC',
    );
    final lists = <ShoppingList>[];
    for (final row in rows) {
      lists.add(await _readList(database, row));
    }
    return lists;
  }

  @override
  Future<void> save(ShoppingList list) async {
    final database = await _appDatabase.database;
    await database.transaction((transaction) async {
      final now = DateTime.now().toUtc().toIso8601String();
      final previous = await transaction.query(
        'shopping_lists',
        columns: ['created_at'],
        where: 'id = ?',
        whereArgs: [list.id],
        limit: 1,
      );
      await transaction.insert('shopping_lists', {
        'id': list.id,
        'plan_id': list.planId,
        'week_start': DateOnly.encode(list.weekStart),
        'end_date': DateOnly.encode(list.endDate),
        'status': list.status.name,
        'created_at': previous.isEmpty
            ? now
            : previous.single['created_at'] as String,
        'updated_at': now,
        'completed_at': list.completedAt?.toUtc().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await transaction.delete(
        'shopping_items',
        where: 'shopping_list_id = ?',
        whereArgs: [list.id],
      );
      for (var position = 0; position < list.items.length; position++) {
        final item = list.items[position];
        await transaction.insert('shopping_items', {
          'id': item.id,
          'shopping_list_id': list.id,
          'ingredient_name': item.name,
          'normalized_name': item.normalizedName,
          'quantity': item.quantity,
          'unit': item.unit.name,
          'is_manual': item.isManual ? 1 : 0,
          'in_pantry': item.inPantry ? 1 : 0,
          'is_purchased': item.isPurchased ? 1 : 0,
          'substitution': item.substitution,
          'product_type': item.productType.name,
          'resolution': item.resolution.name,
          'needed_by': item.neededBy == null
              ? null
              : DateOnly.encode(item.neededBy!),
          'position': position,
        });
        for (final source in item.sources) {
          await transaction.insert('shopping_item_sources', {
            'id': source.id,
            'shopping_item_id': item.id,
            'recipe_id': source.recipeId,
            'recipe_name': source.recipeName,
            'quantity': source.quantity,
            'needed_on': source.neededOn == null
                ? null
                : DateOnly.encode(source.neededOn!),
          });
        }
      }
    });
  }

  Future<ShoppingList> _readList(
    DatabaseExecutor database,
    Map<String, Object?> listRow,
  ) async {
    final itemRows = await database.query(
      'shopping_items',
      where: 'shopping_list_id = ?',
      whereArgs: [listRow['id']],
      orderBy: 'position',
    );
    final items = <ShoppingItem>[];
    for (final row in itemRows) {
      items.add(await _readItem(database, row));
    }
    final completedAt = listRow['completed_at'] as String?;
    return ShoppingList(
      id: listRow['id']! as String,
      weekStart: DateOnly.decode(listRow['week_start']! as String),
      status: ShoppingListStatus.values.byName(listRow['status']! as String),
      completedAt: completedAt == null ? null : DateTime.parse(completedAt),
      planId: listRow['plan_id'] as String?,
      endDate: listRow['end_date'] == null
          ? null
          : DateOnly.decode(listRow['end_date']! as String),
      items: items,
    );
  }

  Future<ShoppingItem> _readItem(
    DatabaseExecutor database,
    Map<String, Object?> row,
  ) async {
    final sourceRows = await database.query(
      'shopping_item_sources',
      where: 'shopping_item_id = ?',
      whereArgs: [row['id']],
    );
    return ShoppingItem(
      id: row['id']! as String,
      name: row['ingredient_name']! as String,
      normalizedName: row['normalized_name']! as String,
      quantity: (row['quantity']! as num).toDouble(),
      unit: MeasurementUnit.values.byName(row['unit']! as String),
      isManual: row['is_manual'] == 1,
      inPantry: row['in_pantry'] == 1,
      isPurchased: row['is_purchased'] == 1,
      substitution: row['substitution'] as String?,
      productType: ProductType.values.byName(
        (row['product_type'] as String?) ?? ProductType.food.name,
      ),
      resolution: ShoppingItemResolution.values.byName(
        (row['resolution'] as String?) ?? ShoppingItemResolution.pending.name,
      ),
      neededBy: row['needed_by'] == null
          ? null
          : DateOnly.decode(row['needed_by']! as String),
      sources: sourceRows.map((source) {
        return ShoppingItemSource(
          id: source['id']! as String,
          recipeId: source['recipe_id'] as String?,
          recipeName: source['recipe_name']! as String,
          quantity: (source['quantity']! as num).toDouble(),
          neededOn: source['needed_on'] == null
              ? null
              : DateOnly.decode(source['needed_on']! as String),
        );
      }).toList(),
    );
  }
}
