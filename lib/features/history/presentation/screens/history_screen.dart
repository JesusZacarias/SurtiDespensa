import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/features/history/presentation/view_models/history_view_model.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HistoryViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: switch (viewModel.status) {
        HistoryStatus.initial || HistoryStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        HistoryStatus.failure => Center(
          child: OutlinedButton(
            onPressed: viewModel.load,
            child: const Text('Reintentar'),
          ),
        ),
        HistoryStatus.success when viewModel.entries.isEmpty => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Cuando finalices una compra aparecerá aquí.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        HistoryStatus.success => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: viewModel.entries.length,
          itemBuilder: (context, index) {
            final entry = viewModel.entries[index];
            final list = entry.shoppingList;
            final end = list.endDate;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(
                  '${list.weekStart.day}/${list.weekStart.month} – '
                  '${end.day}/${end.month}/${end.year}',
                ),
                subtitle: Text(
                  '${list.items.length} productos · '
                  '${entry.preparedMeals}/${entry.meals.length} comidas preparadas',
                ),
                children: [
                  if (entry.meals.isNotEmpty)
                    const ListTile(
                      title: Text(
                        'Comidas planeadas',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  for (final meal in entry.meals)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        meal.isPrepared
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text(meal.displayName),
                      subtitle: Text(meal.momentLabel),
                    ),
                  const Divider(),
                  const ListTile(
                    title: Text(
                      'Productos',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  for (final item in list.items)
                    ListTile(
                      dense: true,
                      title: Text(item.name),
                      subtitle: Text(_itemDescription(item)),
                      // SQLite conserva la cantidad como double. Para la interfaz
                      // evitamos mostrar decimales innecesarios: 2.0 se presenta
                      // como 2, mientras que 2.5 conserva su parte decimal.
                      trailing: Text(
                        '${_formatQuantity(item.quantity)} ${item.unit.label}',
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      },
    );
  }
}

String _formatQuantity(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

String _itemDescription(ShoppingItem item) {
  final status = item.inPantry
      ? 'Ya estaba en casa'
      : item.isPurchased
      ? 'Comprado'
      : 'Pendiente al cerrar';
  final substitution = item.substitution;
  return substitution == null ? status : '$status · Sustitución: $substitution';
}
