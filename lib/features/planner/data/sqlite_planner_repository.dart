import 'package:sqflite/sqflite.dart';
import 'package:surtidespensa/core/database/database_config.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/planner/models/meal_plan.dart';

class SqlitePlannerRepository implements PlannerRepository {
  SqlitePlannerRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<MealPlan?> getOpenPlan() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'meal_plans',
      where: 'status != ?',
      whereArgs: [MealPlanStatus.completed.name],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : _planFromRow(rows.single);
  }

  @override
  Future<List<MealPlan>> getCompletedPlans() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'meal_plans',
      where: 'status = ?',
      whereArgs: [MealPlanStatus.completed.name],
      orderBy: 'completed_at DESC',
    );
    return rows.map(_planFromRow).toList(growable: false);
  }

  @override
  Future<void> savePlan(MealPlan plan) async {
    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final previous = await database.query(
      'meal_plans',
      columns: ['created_at'],
      where: 'id = ?',
      whereArgs: [plan.id],
      limit: 1,
    );
    await database.insert('meal_plans', {
      'id': plan.id,
      'start_date': DateOnly.encode(plan.startDate),
      'end_date': DateOnly.encode(plan.endDate),
      'status': plan.status.name,
      'created_at': previous.isEmpty
          ? now
          : previous.single['created_at'] as String,
      'updated_at': now,
      'completed_at': plan.completedAt?.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<PlannedMeal>> getForPlan(String planId) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'planned_meals',
      where: 'plan_id = ? AND deleted_at IS NULL',
      whereArgs: [planId],
      orderBy: 'meal_date, position',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<List<PlannedMeal>> getForWeek(DateTime weekStart) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'planned_meals',
      where: 'week_start = ? AND deleted_at IS NULL',
      whereArgs: [DateOnly.encode(DateOnly.weekStart(weekStart))],
      orderBy: 'meal_date, position',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> save(PlannedMeal meal) async {
    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final previous = await database.query(
      'planned_meals',
      columns: ['created_at'],
      where: 'id = ?',
      whereArgs: [meal.id],
      limit: 1,
    );
    await database.insert('planned_meals', {
      'id': meal.id,
      'plan_id': meal.planId,
      'week_start': DateOnly.encode(DateOnly.weekStart(meal.date)),
      'meal_date': DateOnly.encode(meal.date),
      'moment': meal.moment.name,
      'custom_moment': meal.customMoment,
      'recipe_id': meal.recipeId,
      // Guardamos el nombre como snapshot: si la receta cambia mañana, el
      // historial puede explicar qué se planeó hoy.
      'recipe_name': meal.displayName,
      'servings': meal.servings,
      'position': meal.position,
      'is_prepared': meal.isPrepared ? 1 : 0,
      'created_at': previous.isEmpty
          ? now
          : previous.single['created_at'] as String,
      'updated_at': now,
      'deleted_at': null,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteById(String id) async {
    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await database.update(
      'planned_meals',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  PlannedMeal _fromRow(Map<String, Object?> row) {
    return PlannedMeal(
      id: row['id']! as String,
      date: DateOnly.decode(row['meal_date']! as String),
      moment: MealMoment.values.byName(row['moment']! as String),
      customMoment: row['custom_moment'] as String?,
      recipeId: row['recipe_id'] as String?,
      displayName: row['recipe_name']! as String,
      servings: row['servings']! as int,
      position: row['position']! as int,
      isPrepared: row['is_prepared'] == 1,
      planId: row['plan_id'] as String?,
    );
  }

  MealPlan _planFromRow(Map<String, Object?> row) => MealPlan(
    id: row['id']! as String,
    startDate: DateOnly.decode(row['start_date']! as String),
    endDate: DateOnly.decode(row['end_date']! as String),
    status: MealPlanStatus.values.byName(row['status']! as String),
    completedAt: row['completed_at'] == null
        ? null
        : DateTime.parse(row['completed_at']! as String),
  );
}
