import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:surtidespensa/core/utils/date_only.dart';
import 'package:surtidespensa/features/history/presentation/screens/history_screen.dart';
import 'package:surtidespensa/features/history/presentation/view_models/history_view_model.dart';
import 'package:surtidespensa/features/planner/data/in_memory_planner_repository.dart';
import 'package:surtidespensa/features/recipes/models/measurement_unit.dart';
import 'package:surtidespensa/features/shopping/data/in_memory_shopping_repository.dart';
import 'package:surtidespensa/features/shopping/models/shopping_item.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';

void main() {
  testWidgets('conserva la sustitución dentro del historial cerrado', (
    tester,
  ) async {
    final shoppingRepository = InMemoryShoppingRepository();
    final weekStart = DateOnly.weekStart(DateTime.now());
    await shoppingRepository.save(
      ShoppingList(
        id: 'list-1',
        weekStart: weekStart,
        items: [
          ShoppingItem(
            id: 'item-1',
            name: 'Jitomate',
            normalizedName: 'jitomate',
            quantity: 2,
            unit: MeasurementUnit.piece,
            sources: const [],
            isPurchased: true,
            substitution: 'Chile poblano',
          ),
        ],
        status: ShoppingListStatus.completed,
        completedAt: DateTime.now(),
      ),
    );
    final viewModel = HistoryViewModel(
      shoppingRepository,
      InMemoryPlannerRepository(),
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sustitución: Chile poblano'), findsOneWidget);
  });
}
