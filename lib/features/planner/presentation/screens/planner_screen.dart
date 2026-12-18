import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/app/router/app_router.dart';
import 'package:surtidespensa/app/theme/app_colors.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/planner/models/meal_moment.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/planner/presentation/view_models/planner_view_model.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PlannerViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Plan de comidas')),
      body: switch (viewModel.status) {
        PlannerStatus.initial || PlannerStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        PlannerStatus.failure => _PlannerError(
          message: viewModel.errorMessage ?? 'Ocurrió un error.',
          onRetry: viewModel.load,
        ),
        PlannerStatus.success when viewModel.plan == null => _EmptyPlan(
          onCreate: () => _createPlan(context, viewModel),
        ),
        PlannerStatus.success => _WeekBoard(viewModel: viewModel),
      },
    );
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.date_range_outlined,
            size: 68,
            color: AppColors.primary,
          ),
          const SizedBox(height: 18),
          Text(
            'Crea tu siguiente plan',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Elige los días que deseas cubrir. Puede ser de miércoles a martes o cualquier periodo de hasta 14 días.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.hint),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Crear plan'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _createPlan(
  BuildContext context,
  PlannerViewModel viewModel,
) async {
  final today = DateOnly.normalize(DateTime.now());
  final range = await showDateRangePicker(
    context: context,
    firstDate: today,
    lastDate: today.add(const Duration(days: 365)),
    initialDateRange: DateTimeRange(
      start: today,
      end: today.add(const Duration(days: 6)),
    ),
    helpText: 'PERIODO DEL PLAN (MÁXIMO 14 DÍAS)',
    saveText: 'CREAR PLAN',
  );
  if (range == null || !context.mounted) return;
  if (range.duration.inDays > 13) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Selecciona un máximo de 14 días.')),
    );
    return;
  }
  final created = await viewModel.createPlan(range.start, range.end);
  if (!created && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(viewModel.errorMessage ?? 'No se creó el plan.')),
    );
  }
}

class _WeekBoard extends StatelessWidget {
  const _WeekBoard({required this.viewModel});

  final PlannerViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    VoidCallback? primaryAction;
    if (viewModel.canFinalizePlan && !viewModel.isFinalizingPlan) {
      primaryAction = () => _finalizePlan(context, viewModel);
    }
    final isBusy = viewModel.isFinalizingPlan || viewModel.isDuplicatingWeek;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Text(
            _periodTitle(viewModel.plan!.startDate, viewModel.plan!.endDate),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: AppColors.label, fontWeight: FontWeight.w700),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            viewModel.hasOnlyFreeMeals
                ? 'Las comidas libres no agregan ingredientes a la lista de compras.'
                : 'Mantén presionada una comida y arrástrala hacia otro día. Solo puedes tener un plan abierto.',
            style: TextStyle(color: AppColors.hint),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: viewModel.days.length,
            itemBuilder: (context, index) {
              final date = viewModel.days[index];
              return _DayDropTarget(
                date: date,
                meals: viewModel.mealsFor(date),
                isPlanLocked: viewModel.isPlanLocked,
                canTogglePrepared: true,
                onAdd: () => _showAddMealSheet(context, date, viewModel),
                onMove: viewModel.moveMeal,
                onDelete: viewModel.deleteMeal,
                onTogglePrepared: viewModel.togglePrepared,
                onMoveWithMenu: (meal) =>
                    _showMoveSheet(context, meal, viewModel),
                onMealTap: (meal) => _showMealDetails(context, meal, viewModel),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: primaryAction,
                icon: isBusy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.shopping_cart_checkout),
                label: Text(
                  viewModel.hasOnlyFreeMeals
                      ? 'Sin ingredientes para comprar'
                      : viewModel.hasDraftShoppingList
                      ? 'Actualizar lista de compras'
                      : 'Finalizar plan',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _periodTitle(DateTime start, DateTime end) {
    return '${start.day}/${start.month} – ${end.day}/${end.month}/${end.year}';
  }
}

class _DayDropTarget extends StatelessWidget {
  const _DayDropTarget({
    required this.date,
    required this.meals,
    required this.isPlanLocked,
    required this.canTogglePrepared,
    required this.onAdd,
    required this.onMove,
    required this.onDelete,
    required this.onTogglePrepared,
    required this.onMoveWithMenu,
    required this.onMealTap,
  });

  final DateTime date;
  final List<PlannedMeal> meals;
  final bool isPlanLocked;
  final bool canTogglePrepared;
  final VoidCallback onAdd;
  final Future<void> Function(PlannedMeal, DateTime) onMove;
  final Future<void> Function(String) onDelete;
  final Future<void> Function(PlannedMeal) onTogglePrepared;
  final Future<void> Function(PlannedMeal) onMoveWithMenu;
  final Future<void> Function(PlannedMeal) onMealTap;

  @override
  Widget build(BuildContext context) {
    return DragTarget<PlannedMeal>(
      onWillAcceptWithDetails: (details) =>
          !isPlanLocked &&
          DateOnly.normalize(details.data.date) != DateOnly.normalize(date),
      onAcceptWithDetails: (details) => onMove(details.data, date),
      builder: (context, candidateData, rejectedData) {
        final isTarget = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isTarget ? AppColors.primaryContainer : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isTarget ? AppColors.primary : AppColors.border,
              width: isTarget ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _dayLabel(date),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Agregar comida',
                    onPressed: isPlanLocked ? null : onAdd,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              if (meals.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    isTarget ? 'Suelta aquí' : 'Sin comidas planeadas',
                    style: const TextStyle(color: AppColors.hint),
                  ),
                )
              else
                for (final meal in meals)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _DraggableMealCard(
                      meal: meal,
                      canEditPlan: !isPlanLocked,
                      canTogglePrepared: canTogglePrepared,
                      onDelete: () => onDelete(meal.id),
                      onTogglePrepared: () => onTogglePrepared(meal),
                      onMoveWithMenu: () => onMoveWithMenu(meal),
                      onTap: () => onMealTap(meal),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  static String _dayLabel(DateTime date) {
    const days = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    return '${days[date.weekday - 1]} ${date.day}';
  }
}

class _DraggableMealCard extends StatelessWidget {
  const _DraggableMealCard({
    required this.meal,
    required this.canEditPlan,
    required this.canTogglePrepared,
    required this.onDelete,
    required this.onTogglePrepared,
    required this.onMoveWithMenu,
    required this.onTap,
  });

  final PlannedMeal meal;
  final bool canEditPlan;
  final bool canTogglePrepared;
  final VoidCallback onDelete;
  final VoidCallback onTogglePrepared;
  final VoidCallback onMoveWithMenu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final card = _MealCard(
      meal: meal,
      onDelete: onDelete,
      onTogglePrepared: onTogglePrepared,
      onMoveWithMenu: onMoveWithMenu,
      onTap: onTap,
      canEditPlan: canEditPlan,
      canTogglePrepared: canTogglePrepared,
    );
    if (!canEditPlan) return card;
    return LongPressDraggable<PlannedMeal>(
      data: meal,
      delay: const Duration(milliseconds: 280),
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(width: 300, child: _MealCard(meal: meal)),
      ),
      childWhenDragging: Opacity(opacity: .35, child: card),
      child: card,
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.meal,
    this.onDelete,
    this.onTogglePrepared,
    this.onMoveWithMenu,
    this.onTap,
    this.canEditPlan = false,
    this.canTogglePrepared = false,
  });

  final PlannedMeal meal;
  final VoidCallback? onDelete;
  final VoidCallback? onTogglePrepared;
  final VoidCallback? onMoveWithMenu;
  final VoidCallback? onTap;
  final bool canEditPlan;
  final bool canTogglePrepared;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: meal.isPrepared
          ? AppColors.primaryContainer
          : AppColors.palePrimary,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        onTap: onTap,
        dense: true,
        leading: Icon(
          meal.isFreeMeal ? Icons.storefront_outlined : Icons.drag_indicator,
          color: AppColors.primary,
        ),
        title: Text(
          meal.displayName,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            decoration: meal.isPrepared ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          meal.isFreeMeal
              ? meal.momentLabel
              : '${meal.momentLabel} · ${meal.servings} personas',
        ),
        trailing: onDelete == null || (!canEditPlan && !canTogglePrepared)
            ? null
            : PopupMenuButton<String>(
                tooltip: 'Opciones de comida',
                onSelected: (value) {
                  if (value == 'move') onMoveWithMenu?.call();
                  if (value == 'prepared') onTogglePrepared?.call();
                  if (value == 'delete') onDelete?.call();
                },
                itemBuilder: (context) => [
                  if (canEditPlan)
                    const PopupMenuItem(value: 'move', child: Text('Mover a…')),
                  if (canTogglePrepared)
                    PopupMenuItem(
                      value: 'prepared',
                      child: Text(
                        meal.isPrepared
                            ? 'Marcar pendiente'
                            : 'Marcar preparada',
                      ),
                    ),
                  if (canEditPlan)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Eliminar'),
                    ),
                ],
              ),
      ),
    );
  }
}

Future<void> _finalizePlan(
  BuildContext context,
  PlannerViewModel viewModel,
) async {
  final succeeded = await viewModel.finalizePlan();
  if (!context.mounted) return;
  if (!succeeded) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          viewModel.errorMessage ?? 'Agrega al menos una receta al plan.',
        ),
      ),
    );
    return;
  }

  // Enviamos la semana en la URL para que Compras abra exactamente el plan
  // que el usuario estaba viendo, incluso si navegó a otra semana.
  context.go('${AppRouter.shoppingPath}?planId=${viewModel.plan!.id}');
}

Future<void> _showMealDetails(
  BuildContext context,
  PlannedMeal meal,
  PlannerViewModel viewModel,
) async {
  final ingredients = viewModel.ingredientsFor(meal);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * .78,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meal.displayName,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                meal.isFreeMeal
                    ? meal.momentLabel
                    : '${meal.momentLabel} · ${meal.servings} personas',
                style: const TextStyle(color: AppColors.hint),
              ),
              const SizedBox(height: 18),
              Text(
                'Ingredientes para esta comida',
                style: Theme.of(sheetContext).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (ingredients.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    meal.isFreeMeal
                        ? 'Esta comida libre no agrega productos a la compra.'
                        : 'La receta ya no está disponible en el catálogo.',
                    style: const TextStyle(color: AppColors.hint),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: ingredients.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final ingredient = ingredients[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.primary,
                        ),
                        title: Text(ingredient.name),
                        trailing: Text(
                          '${_formatQuantity(ingredient.quantity)} '
                          '${ingredient.unit.label}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _formatQuantity(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

Future<void> _showAddMealSheet(
  BuildContext context,
  DateTime date,
  PlannerViewModel viewModel,
) async {
  String? selectedRecipeId = viewModel.recipes.isEmpty
      ? '__free__'
      : viewModel.recipes.first.id;
  var moment = MealMoment.lunch;
  var freeMealLabel = '';
  var customMomentLabel = '';

  // El formulario solo recopila datos. La escritura se realiza después de que
  // el modal terminó de cerrarse; así `load()` puede reconstruir la pantalla
  // sin desmontar widgets que todavía dependan del árbol del bottom sheet.
  final draft = await showModalBottomSheet<_MealDraft>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          final isFreeMeal = selectedRecipeId == '__free__';
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                24,
                20,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Agregar comida',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRecipeId,
                    decoration: const InputDecoration(labelText: 'Receta'),
                    items: [
                      for (final recipe in viewModel.recipes)
                        DropdownMenuItem(
                          value: recipe.id,
                          child: Text(recipe.name),
                        ),
                      const DropdownMenuItem(
                        value: '__free__',
                        child: Text('Comida libre / fuera / sobras'),
                      ),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => selectedRecipeId = value),
                  ),
                  if (isFreeMeal) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      onChanged: (value) => freeMealLabel = value,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        hintText: 'Ej. Comer fuera',
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<MealMoment>(
                    initialValue: moment,
                    decoration: const InputDecoration(labelText: 'Momento'),
                    items: MealMoment.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setSheetState(() => moment = value);
                    },
                  ),
                  if (moment == MealMoment.custom) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      onChanged: (value) => customMomentLabel = value,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del momento',
                        hintText: 'Ej. Después de entrenar',
                      ),
                    ),
                  ],
                  if (!isFreeMeal) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Se usarán las porciones definidas en la receta.',
                      style: TextStyle(color: AppColors.hint),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final customMoment = customMomentLabel.trim();
                        if (moment == MealMoment.custom &&
                            customMoment.isEmpty) {
                          return;
                        }
                        final trimmedFreeMealLabel = freeMealLabel.trim();
                        if (isFreeMeal && trimmedFreeMealLabel.isEmpty) return;

                        Navigator.pop(
                          sheetContext,
                          _MealDraft(
                            recipeId: isFreeMeal ? null : selectedRecipeId,
                            freeMealLabel: isFreeMeal
                                ? trimmedFreeMealLabel
                                : null,
                            moment: moment,
                            customMoment: customMoment,
                          ),
                        );
                      },
                      child: const Text('Agregar al plan'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  if (draft == null) return;
  if (draft.isFreeMeal) {
    await viewModel.addFreeMeal(
      label: draft.freeMealLabel!,
      date: date,
      moment: draft.moment,
      customMoment: draft.customMoment,
    );
    return;
  }

  final recipe = viewModel.recipes.firstWhere(
    (recipe) => recipe.id == draft.recipeId,
  );
  await viewModel.addRecipe(
    recipe: recipe,
    date: date,
    moment: draft.moment,
    customMoment: draft.customMoment,
  );
}

/// Datos confirmados por el formulario antes de modificar el estado del plan.
///
/// Mantener este objeto separado del widget evita que el modal conozca SQLite o
/// decida cuándo recargar la pantalla. También facilita reutilizar el formulario
/// cuando exista una fuente sincronizada con Supabase.
class _MealDraft {
  const _MealDraft({
    required this.recipeId,
    required this.freeMealLabel,
    required this.moment,
    required this.customMoment,
  });

  final String? recipeId;
  final String? freeMealLabel;
  final MealMoment moment;
  final String customMoment;

  bool get isFreeMeal => recipeId == null;
}

Future<void> _showMoveSheet(
  BuildContext context,
  PlannedMeal meal,
  PlannerViewModel viewModel,
) async {
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          const ListTile(title: Text('Mover comida a…')),
          for (final day in viewModel.days)
            ListTile(
              enabled: DateOnly.normalize(day) != meal.date,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(_DayDropTarget._dayLabel(day)),
              onTap: () async {
                await viewModel.moveMeal(meal, day);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
            ),
        ],
      ),
    ),
  );
}

class _PlannerError extends StatelessWidget {
  const _PlannerError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
