import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/app/widgets/app_shell.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/history/presentation/screens/history_screen.dart';
import 'package:surtidespensa/features/history/presentation/view_models/history_view_model.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/presentation/screens/planner_screen.dart';
import 'package:surtidespensa/features/planner/presentation/view_models/planner_view_model.dart';
import 'package:surtidespensa/features/recipes/data/recipe_repository.dart';
import 'package:surtidespensa/features/recipes/models/recipe.dart';
import 'package:surtidespensa/features/recipes/presentation/screens/recipe_form_screen.dart';
import 'package:surtidespensa/features/recipes/presentation/screens/recipe_list_screen.dart';
import 'package:surtidespensa/features/recipes/presentation/view_models/recipe_form_view_model.dart';
import 'package:surtidespensa/features/recipes/presentation/view_models/recipe_list_view_model.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/presentation/screens/shopping_screen.dart';
import 'package:surtidespensa/features/shopping/presentation/view_models/shopping_view_model.dart';
import 'package:surtidespensa/features/catalog/data/product_repository.dart';
import 'package:surtidespensa/core/notifications/reminder_service.dart';

/// Configura las rutas y crea los ViewModels propios de cada pantalla.
abstract final class AppRouter {
  static const recipeListPath = '/';
  static const recipeFormPath = '/recipes/new';
  static const plannerPath = '/planner';
  static const shoppingPath = '/shopping';
  static const historyPath = '/history';

  static final router = GoRouter(
    initialLocation: recipeListPath,
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: recipeListPath,
            builder: (context, state) {
              return ChangeNotifierProvider(
                create: (context) =>
                    RecipeListViewModel(context.read<RecipeRepository>())
                      ..load(),
                child: const RecipeListScreen(),
              );
            },
          ),
          GoRoute(
            path: plannerPath,
            builder: (context, state) {
              return ChangeNotifierProvider(
                create: (context) => PlannerViewModel(
                  context.read<PlannerRepository>(),
                  context.read<RecipeRepository>(),
                  context.read<ShoppingRepository>(),
                )..load(),
                child: const PlannerScreen(),
              );
            },
          ),
          GoRoute(
            path: shoppingPath,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => ShoppingViewModel(
                context.read<ShoppingRepository>(),
                context.read<PlannerRepository>(),
                context.read<RecipeRepository>(),
                initialWeekStart: _readWeekStart(
                  state.uri.queryParameters['weekStart'],
                ),
                initialPlanId: state.uri.queryParameters['planId'],
                reminderService: context.read<ReminderService>(),
                productRepository: context.read<ProductRepository>(),
              )..load(),
              child: const ShoppingScreen(),
            ),
          ),
          GoRoute(
            path: historyPath,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => HistoryViewModel(
                context.read<ShoppingRepository>(),
                context.read<PlannerRepository>(),
              )..load(),
              child: const HistoryScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: recipeFormPath,
        name: RecipeFormScreen.name,
        builder: (context, state) {
          return ChangeNotifierProvider(
            create: (context) => RecipeFormViewModel(
              context.read<RecipeRepository>(),
              context.read<ProductRepository>(),
            )..loadCatalog(),
            child: RecipeFormScreen(recipe: state.extra as Recipe?),
          );
        },
      ),
    ],
  );

  static DateTime? _readWeekStart(String? value) {
    if (value == null) return null;
    try {
      return DateOnly.decode(value);
    } on FormatException {
      return null;
    }
  }
}
