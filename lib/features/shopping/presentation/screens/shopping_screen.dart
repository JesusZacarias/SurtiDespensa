import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/app/router/app_router.dart';
import 'package:surtidespensa/app/theme/app_colors.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';
import 'package:surtidespensa/features/shopping/presentation/view_models/shopping_view_model.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';
import 'package:surtidespensa/features/catalog/data/product_repository.dart';

class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ShoppingViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de compras'),
        actions: [
          if (viewModel.status == ShoppingStatus.ready)
            IconButton(
              tooltip: 'Actualizar desde el plan',
              onPressed: viewModel.generate,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      floatingActionButton: viewModel.status == ShoppingStatus.ready
          ? FloatingActionButton.extended(
              onPressed: () => _showManualItemDialog(context, viewModel),
              icon: const Icon(Icons.add),
              label: const Text('Producto'),
            )
          : null,
      body: switch (viewModel.status) {
        ShoppingStatus.initial || ShoppingStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        ShoppingStatus.empty => _EmptyShoppingList(
          onPlan: () => context.go(AppRouter.plannerPath),
        ),
        ShoppingStatus.failure => _ShoppingMessage(
          icon: Icons.error_outline,
          message: viewModel.errorMessage ?? 'Ocurrió un error.',
          actionLabel: 'Reintentar',
          onAction: viewModel.load,
        ),
        ShoppingStatus.ready => _ShoppingListBody(viewModel: viewModel),
        ShoppingStatus.completed => _CompletedShoppingList(
          onHistory: () => context.go(AppRouter.historyPath),
        ),
      },
    );
  }
}

class _CompletedShoppingList extends StatelessWidget {
  const _CompletedShoppingList({required this.onHistory});

  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    return _ShoppingMessage(
      icon: Icons.task_alt,
      message:
          'La compra terminó. Sus productos ya no están activos y quedaron '
          'guardados en el historial.',
      actionLabel: 'Ver historial',
      onAction: () async => onHistory(),
    );
  }
}

class _EmptyShoppingList extends StatelessWidget {
  const _EmptyShoppingList({required this.onPlan});

  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    return _ShoppingMessage(
      icon: Icons.shopping_basket_outlined,
      message:
          'Envía el plan activo para traer aquí sus ingredientes y '
          'cantidades.',
      actionLabel: 'Ir al plan',
      onAction: () async => onPlan(),
    );
  }
}

class _ShoppingListBody extends StatelessWidget {
  const _ShoppingListBody({required this.viewModel});

  final ShoppingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final list = viewModel.list!;
    final groupedItems = [...list.items]
      ..sort((left, right) {
        final type = left.productType.index.compareTo(right.productType.index);
        return type != 0 ? type : left.name.compareTo(right.name);
      });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: list.items.isEmpty
                      ? 0
                      : list.resolvedCount / list.items.length,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 12),
              Text('${list.resolvedCount}/${list.items.length}'),
            ],
          ),
        ),
        if (viewModel.meals.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showPlannedMeals(context, viewModel),
                icon: const Icon(Icons.restaurant_menu),
                label: Text('Ajustar comidas (${viewModel.meals.length})'),
              ),
            ),
          ),
        Expanded(
          child: list.items.isEmpty
              ? const Center(child: Text('El plan no contiene ingredientes.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  children: [
                    for (
                      var index = 0;
                      index < groupedItems.length;
                      index++
                    ) ...[
                      if (index == 0 ||
                          groupedItems[index - 1].productType !=
                              groupedItems[index].productType)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                          child: Text(
                            groupedItems[index].productType.label,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      _ShoppingItemCard(
                        item: groupedItems[index],
                        enabled: true,
                        onPurchased: () =>
                            viewModel.togglePurchased(groupedItems[index]),
                        onPantry: () =>
                            viewModel.toggleInPantry(groupedItems[index]),
                        onSources: () =>
                            _showSources(context, groupedItems[index]),
                        onSubstitute: () => _showSubstitutionDialog(
                          context,
                          viewModel,
                          groupedItems[index],
                        ),
                        onUnavailable: () =>
                            viewModel.markUnavailable(groupedItems[index]),
                        onDelete: groupedItems[index].isManual
                            ? () => viewModel.deleteManualItem(
                                groupedItems[index],
                              )
                            : null,
                      ),
                    ],
                  ],
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () => _confirmCompletion(context, viewModel),
                child: const Text('Concluir plan'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShoppingItemCard extends StatelessWidget {
  const _ShoppingItemCard({
    required this.item,
    required this.enabled,
    required this.onPurchased,
    required this.onPantry,
    required this.onSources,
    required this.onSubstitute,
    required this.onUnavailable,
    this.onDelete,
  });

  final ShoppingItem item;
  final bool enabled;
  final VoidCallback onPurchased;
  final VoidCallback onPantry;
  final VoidCallback onSources;
  final VoidCallback onSubstitute;
  final VoidCallback onUnavailable;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final quantity = _formatQuantity(item.quantity);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Column(
          children: [
            CheckboxListTile(
              value: item.isPurchased,
              onChanged: enabled ? (_) => onPurchased() : null,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                item.name,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  decoration: item.isResolved
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              subtitle: Text(
                '$quantity ${item.unit.label}'
                '${item.neededBy == null ? '' : ' · Se necesita ${_date(item.neededBy!)}'}',
              ),
              secondary: item.isManual
                  ? const Icon(Icons.edit_note, color: AppColors.primary)
                  : null,
            ),
            if (item.substitution != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Sustituir por: ${item.substitution}'),
                ),
              ),
            Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: enabled ? onPantry : null,
                  icon: Icon(
                    item.inPantry ? Icons.home : Icons.home_outlined,
                    size: 19,
                  ),
                  label: Text(item.inPantry ? 'Está en casa' : 'Tengo en casa'),
                ),
                if (!item.isManual)
                  TextButton(
                    onPressed: onSources,
                    child: const Text('Ver procedencia'),
                  ),
                TextButton(
                  onPressed: enabled ? onSubstitute : null,
                  child: const Text('Sustituir'),
                ),
                TextButton.icon(
                  onPressed: enabled ? onUnavailable : null,
                  icon: Icon(
                    item.resolution == ShoppingItemResolution.unavailable
                        ? Icons.report
                        : Icons.report_outlined,
                    size: 18,
                  ),
                  label: const Text('No encontré'),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Eliminar producto manual',
                    onPressed: enabled ? onDelete : null,
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatQuantity(double value) =>
      value == value.truncateToDouble()
      ? '${value.toInt()}'
      : value.toStringAsFixed(2);

  static String _date(DateTime date) => '${date.day}/${date.month}';
}

Future<void> _showPlannedMeals(
  BuildContext context,
  ShoppingViewModel viewModel,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      // El bottom sheet vive en el overlay del Navigator. Recibimos el
      // ViewModel explícitamente y lo escuchamos para no depender del alcance
      // del Provider de la ruta que abrió el modal.
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, child) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .78,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comidas de la semana',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Si retiras una comida, también desaparecerá del plan y '
                    'las cantidades de compra se recalcularán.',
                  ),
                  const SizedBox(height: 12),
                  if (viewModel.meals.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('No quedan comidas en este plan.'),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: viewModel.meals.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final meal = viewModel.meals[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              meal.isFreeMeal
                                  ? Icons.storefront_outlined
                                  : Icons.restaurant_outlined,
                            ),
                            title: Text(meal.displayName),
                            subtitle: Text(
                              meal.isFreeMeal
                                  ? meal.momentLabel
                                  : '${meal.momentLabel} · '
                                        '${meal.servings} personas',
                            ),
                            trailing: IconButton(
                              tooltip: 'Retirar comida',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () =>
                                  _confirmMealRemoval(context, viewModel, meal),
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
                      child: const Text('Listo'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

Future<void> _confirmMealRemoval(
  BuildContext context,
  ShoppingViewModel viewModel,
  PlannedMeal meal,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Retirar comida'),
      content: Text(
        '¿Quitar “${meal.displayName}” del plan? Solo se descontarán las '
        'cantidades aportadas por esta comida.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Retirar'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  final succeeded = await viewModel.removeMeal(meal);
  if (!context.mounted || succeeded) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(viewModel.errorMessage ?? 'No se pudo retirar la comida.'),
    ),
  );
}

Future<void> _showManualItemDialog(
  BuildContext context,
  ShoppingViewModel viewModel,
) async {
  List<Product> products = const [];
  try {
    products = await context.read<ProductRepository>().search('');
  } on ProviderNotFoundException {
    // Las pruebas de widget pueden montar la pantalla sin el árbol global.
  }
  if (!context.mounted) return;
  var name = '';
  var quantityText = '1';
  var unit = MeasurementUnit.piece;
  var productType = ProductType.household;
  final draft = await showDialog<_ManualItemDraft>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Agregar producto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Autocomplete<Product>(
              displayStringForOption: (product) => product.name,
              optionsBuilder: (value) {
                final query = value.text.trim().toLowerCase();
                if (query.isEmpty) return const Iterable<Product>.empty();
                return products.where(
                  (product) =>
                      product.type == productType &&
                      product.normalizedName.contains(query),
                );
              },
              onSelected: (product) {
                name = product.name;
                setDialogState(() => unit = product.preferredUnit);
              },
              fieldViewBuilder:
                  (context, controller, focusNode, onFieldSubmitted) {
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      onChanged: (value) => name = value,
                      decoration: const InputDecoration(labelText: 'Producto'),
                    );
                  },
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: quantityText,
              onChanged: (value) => quantityText = value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Cantidad'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<MeasurementUnit>(
              initialValue: unit,
              items: MeasurementUnit.values
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(value.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setDialogState(() => unit = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ProductType>(
              initialValue: productType,
              decoration: const InputDecoration(labelText: 'Sección'),
              items: ProductType.values
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(value.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setDialogState(() => productType = value);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final quantity = double.tryParse(quantityText.trim());
              if (name.trim().isEmpty || quantity == null || quantity <= 0) {
                return;
              }
              Navigator.pop(
                dialogContext,
                _ManualItemDraft(
                  name: name.trim(),
                  quantity: quantity,
                  unit: unit,
                  productType: productType,
                ),
              );
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    ),
  );
  if (draft == null) return;

  // Guardamos después del cierre para no reconstruir la pantalla mientras el
  // diálogo conserva dependencias activas durante su animación de salida.
  await viewModel.addManualItem(
    name: draft.name,
    quantity: draft.quantity,
    unit: draft.unit,
    productType: draft.productType,
  );
}

Future<void> _showSources(BuildContext context, ShoppingItem item) async {
  await showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Procedencia de ${item.name}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          for (final source in item.sources)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.restaurant_outlined),
              title: Text(source.recipeName),
              trailing: Text(
                '${_ShoppingItemCard._formatQuantity(source.quantity)} ${item.unit.label}',
              ),
            ),
        ],
      ),
    ),
  );
}

Future<void> _showSubstitutionDialog(
  BuildContext context,
  ShoppingViewModel viewModel,
  ShoppingItem item,
) async {
  var substitution = item.substitution ?? '';
  final confirmedSubstitution = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Sustituir en esta compra'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Este cambio no modifica la receta ni las compras anteriores.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: substitution,
            onChanged: (value) => substitution = value,
            decoration: const InputDecoration(
              labelText: 'Producto sustituto',
              hintText: 'Ej. tomate en lugar de jitomate',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, substitution.trim()),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
  if (confirmedSubstitution == null) return;

  // La sustitución pertenece a esta lista. ShoppingList queda como snapshot y
  // una receta editada posteriormente no reescribe compras ya finalizadas.
  await viewModel.setSubstitution(item, confirmedSubstitution);
}

class _ManualItemDraft {
  const _ManualItemDraft({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.productType,
  });

  final String name;
  final double quantity;
  final MeasurementUnit unit;
  final ProductType productType;
}

Future<void> _confirmCompletion(
  BuildContext context,
  ShoppingViewModel viewModel,
) async {
  final unresolved =
      viewModel.list!.items.length - viewModel.list!.resolvedCount;
  final decision = await showDialog<PendingItemsDecision>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Concluir plan'),
      content: Text(
        unresolved == 0
            ? 'Todos los productos están resueltos.'
            : 'Quedan $unresolved productos pendientes. Indica qué debe ocurrir con ellos.',
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(dialogContext, PendingItemsDecision.keepOpen),
          child: const Text('Mantener abierto'),
        ),
        if (unresolved > 0)
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, PendingItemsDecision.notNeeded),
            child: const Text('Ya no se necesitan'),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(
            dialogContext,
            unresolved == 0
                ? PendingItemsDecision.notNeeded
                : PendingItemsDecision.carryOver,
          ),
          child: Text(unresolved == 0 ? 'Concluir' : 'Pasar al siguiente plan'),
        ),
      ],
    ),
  );
  if (decision != null) await viewModel.complete(decision: decision);
}

class _ShoppingMessage extends StatelessWidget {
  const _ShoppingMessage({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final Future<dynamic> Function() onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
