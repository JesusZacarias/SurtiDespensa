import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Abre y versiona la base SQLite utilizada por todas las features.
///
/// Para anotar: una migración es un cambio versionado del esquema. Cuando una
/// versión publicada necesite otra columna, no se borra la base; se incrementa
/// [schemaVersion] y se transforma en `onUpgrade`.
class AppDatabase {
  AppDatabase();

  static const name = 'surtidespensa.db';
  static const schemaVersion = 3;

  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final databasesPath = await getDatabasesPath();
    return openDatabase(
      path.join(databasesPath, name),
      version: schemaVersion,
      onConfigure: (database) async {
        // SQLite no activa llaves foráneas automáticamente.
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        final batch = database.batch();
        batch.execute('''
          CREATE TABLE recipes (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'General',
            base_servings INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted_at TEXT
          )
        ''');
        batch.execute('''
          CREATE TABLE ingredients (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            normalized_name TEXT NOT NULL UNIQUE,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted_at TEXT
          )
        ''');
        batch.execute('''
          CREATE TABLE recipe_ingredients (
            recipe_id TEXT NOT NULL,
            ingredient_id TEXT NOT NULL,
            quantity REAL NOT NULL,
            unit TEXT NOT NULL,
            position INTEGER NOT NULL,
            PRIMARY KEY (recipe_id, ingredient_id),
            FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE,
            FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)
          )
        ''');
        batch.execute('''
          CREATE TABLE meal_plans (
            id TEXT PRIMARY KEY,
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            completed_at TEXT
          )
        ''');
        batch.execute('''
          CREATE TABLE planned_meals (
            id TEXT PRIMARY KEY,
            plan_id TEXT,
            week_start TEXT NOT NULL,
            meal_date TEXT NOT NULL,
            moment TEXT NOT NULL,
            custom_moment TEXT,
            recipe_id TEXT,
            recipe_name TEXT NOT NULL,
            servings INTEGER NOT NULL,
            position INTEGER NOT NULL,
            is_prepared INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted_at TEXT,
            FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE SET NULL,
            FOREIGN KEY (plan_id) REFERENCES meal_plans(id)
          )
        ''');
        batch.execute('''
          CREATE TABLE shopping_lists (
            id TEXT PRIMARY KEY,
            plan_id TEXT,
            week_start TEXT NOT NULL UNIQUE,
            end_date TEXT,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            completed_at TEXT
          )
        ''');
        batch.execute('''
          CREATE TABLE shopping_items (
            id TEXT PRIMARY KEY,
            shopping_list_id TEXT NOT NULL,
            ingredient_name TEXT NOT NULL,
            normalized_name TEXT NOT NULL,
            quantity REAL NOT NULL,
            unit TEXT NOT NULL,
            is_manual INTEGER NOT NULL DEFAULT 0,
            in_pantry INTEGER NOT NULL DEFAULT 0,
            is_purchased INTEGER NOT NULL DEFAULT 0,
            substitution TEXT,
            product_type TEXT NOT NULL DEFAULT 'food',
            resolution TEXT NOT NULL DEFAULT 'pending',
            needed_by TEXT,
            position INTEGER NOT NULL,
            FOREIGN KEY (shopping_list_id) REFERENCES shopping_lists(id)
              ON DELETE CASCADE
          )
        ''');
        batch.execute('''
          CREATE TABLE shopping_item_sources (
            id TEXT PRIMARY KEY,
            shopping_item_id TEXT NOT NULL,
            recipe_id TEXT,
            recipe_name TEXT NOT NULL,
            quantity REAL NOT NULL,
            needed_on TEXT,
            FOREIGN KEY (shopping_item_id) REFERENCES shopping_items(id)
              ON DELETE CASCADE
          )
        ''');
        batch.execute('''
          CREATE TABLE products (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            normalized_name TEXT NOT NULL UNIQUE,
            category TEXT NOT NULL,
            product_type TEXT NOT NULL,
            preferred_unit TEXT NOT NULL,
            is_custom INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted_at TEXT
          )
        ''');
        batch.execute(
          'CREATE INDEX idx_planned_meals_week ON planned_meals(week_start)',
        );
        batch.execute(
          'CREATE INDEX idx_shopping_items_list ON shopping_items(shopping_list_id)',
        );
        await batch.commit(noResult: true);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute(
            "ALTER TABLE recipes ADD COLUMN category TEXT NOT NULL "
            "DEFAULT 'General'",
          );
        }
        if (oldVersion < 3) {
          // Las columnas antiguas se conservan durante esta versión para poder
          // migrar instalaciones reales sin perder su historial semanal.
          await database.execute('''
            CREATE TABLE meal_plans (
              id TEXT PRIMARY KEY,
              start_date TEXT NOT NULL,
              end_date TEXT NOT NULL,
              status TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              completed_at TEXT
            )
          ''');
          await database.execute(
            'ALTER TABLE planned_meals ADD COLUMN plan_id TEXT',
          );
          await database.execute(
            'ALTER TABLE shopping_lists ADD COLUMN plan_id TEXT',
          );
          await database.execute(
            'ALTER TABLE shopping_lists ADD COLUMN end_date TEXT',
          );
          await database.execute(
            "ALTER TABLE shopping_items ADD COLUMN product_type TEXT NOT NULL DEFAULT 'food'",
          );
          await database.execute(
            "ALTER TABLE shopping_items ADD COLUMN resolution TEXT NOT NULL DEFAULT 'pending'",
          );
          await database.execute(
            'ALTER TABLE shopping_items ADD COLUMN needed_by TEXT',
          );
          await database.execute(
            'ALTER TABLE shopping_item_sources ADD COLUMN needed_on TEXT',
          );
          await database.execute('''
            CREATE TABLE products (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              normalized_name TEXT NOT NULL UNIQUE,
              category TEXT NOT NULL,
              product_type TEXT NOT NULL,
              preferred_unit TEXT NOT NULL,
              is_custom INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT
            )
          ''');

          // Cada semana histórica se convierte en un periodo de siete días.
          // Los planes completados quedan cerrados y el borrador más reciente
          // puede continuar abierto.
          final weeks = await database.rawQuery('''
            SELECT week_start, MAX(updated_at) AS updated_at
            FROM (
              SELECT week_start, updated_at FROM planned_meals WHERE deleted_at IS NULL
              UNION ALL
              SELECT week_start, updated_at FROM shopping_lists
            )
            GROUP BY week_start
          ''');
          for (final row in weeks) {
            final startText = row['week_start']! as String;
            final start = DateTime.parse(startText);
            final end = start.add(const Duration(days: 6));
            final planId = 'legacy-$startText';
            final listRows = await database.query(
              'shopping_lists',
              columns: ['status', 'completed_at'],
              where: 'week_start = ?',
              whereArgs: [startText],
              limit: 1,
            );
            final completed =
                listRows.isNotEmpty && listRows.single['status'] == 'completed';
            final now = DateTime.now().toUtc().toIso8601String();
            await database.insert('meal_plans', {
              'id': planId,
              'start_date': startText,
              'end_date': end.toIso8601String().substring(0, 10),
              'status': completed
                  ? 'completed'
                  : listRows.isNotEmpty
                  ? 'shopping'
                  : 'planning',
              'created_at': now,
              'updated_at': row['updated_at'] ?? now,
              'completed_at': listRows.isEmpty
                  ? null
                  : listRows.single['completed_at'],
            });
            await database.update(
              'planned_meals',
              {'plan_id': planId},
              where: 'week_start = ?',
              whereArgs: [startText],
            );
            await database.update(
              'shopping_lists',
              {
                'plan_id': planId,
                'end_date': end.toIso8601String().substring(0, 10),
              },
              where: 'week_start = ?',
              whereArgs: [startText],
            );
          }
        }
      },
    );
  }

  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }
}
