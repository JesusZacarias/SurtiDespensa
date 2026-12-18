import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/app/router/app_router.dart';
import 'package:surtidespensa/app/theme/app_theme.dart';
import 'package:surtidespensa/core/database/database_config.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/data/sqlite_planner_repository.dart';
import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/data/sqlite_recipe_repository.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/data/sqlite_shopping_repository.dart';
import 'package:surtidespensa/features/catalog/data/product_repository.dart';
import 'package:surtidespensa/features/catalog/data/sqlite_product_repository.dart';
import 'package:surtidespensa/core/notifications/reminder_service.dart';
import 'package:surtidespensa/core/notifications/local_reminder_service.dart';

/// Prepara las dependencias globales y arranca la aplicación.
Future<void> startSurtiDespensa() async {
  WidgetsFlutterBinding.ensureInitialized();
  final reminders = LocalReminderService();
  await reminders.initialize();
  runApp(SurtiDespensaApp(reminderService: reminders));
}

/// Widget raíz de SurtiDespensa.
///
/// Su trabajo es ensamblar dependencias globales, tema y navegación.
/// No contiene reglas relacionadas con recetas.
class SurtiDespensaApp extends StatelessWidget {
  const SurtiDespensaApp({
    this.recipeRepository,
    this.plannerRepository,
    this.shoppingRepository,
    this.reminderService,
    super.key,
  });

  /// Las pruebas pueden inyectar un repositorio en memoria. Producción omite
  /// este parámetro y usa SQLite.
  final RecipeRepository? recipeRepository;
  final PlannerRepository? plannerRepository;
  final ShoppingRepository? shoppingRepository;
  final ReminderService? reminderService;

  @override
  Widget build(BuildContext context) {
    final appDatabase = AppDatabase();
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: appDatabase),
        Provider<RecipeRepository>(
          create: (_) =>
              recipeRepository ?? SqliteRecipeRepository(appDatabase),
        ),
        Provider<ProductRepository>(
          create: (_) => SqliteProductRepository(appDatabase),
        ),
        Provider<ReminderService>.value(
          value: reminderService ?? const NoOpReminderService(),
        ),
        Provider<PlannerRepository>(
          create: (_) =>
              plannerRepository ?? SqlitePlannerRepository(appDatabase),
        ),
        Provider<ShoppingRepository>(
          create: (_) =>
              shoppingRepository ?? SqliteShoppingRepository(appDatabase),
        ),
      ],
      child: MaterialApp.router(
        title: 'SurtiDespensa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
