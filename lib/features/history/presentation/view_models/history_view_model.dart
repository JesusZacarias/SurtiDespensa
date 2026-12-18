import 'package:flutter/foundation.dart';
import 'package:surtidespensa/features/planner/data/planner_repository.dart';
import 'package:surtidespensa/features/planner/models/planned_meal.dart';
import 'package:surtidespensa/features/shopping/data/shopping_repository.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';

enum HistoryStatus { initial, loading, success, failure }

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._repository, this._plannerRepository);

  final ShoppingRepository _repository;
  final PlannerRepository _plannerRepository;

  HistoryStatus _status = HistoryStatus.initial;
  HistoryStatus get status => _status;

  List<HistoryEntry> _entries = const [];
  List<HistoryEntry> get entries => _entries;

  Future<void> load() async {
    _status = HistoryStatus.loading;
    notifyListeners();
    try {
      final lists = await _repository.getCompleted();
      final entries = <HistoryEntry>[];
      for (final list in lists) {
        entries.add(
          HistoryEntry(
            shoppingList: list,
            meals: await _plannerRepository.getForWeek(list.weekStart),
          ),
        );
      }
      _entries = List.unmodifiable(entries);
      _status = HistoryStatus.success;
    } on Object {
      _status = HistoryStatus.failure;
    }
    notifyListeners();
  }
}

/// Modelo de lectura exclusivo de la pantalla de historial.
class HistoryEntry {
  const HistoryEntry({required this.shoppingList, required this.meals});

  final ShoppingList shoppingList;
  final List<PlannedMeal> meals;

  int get preparedMeals => meals.where((meal) => meal.isPrepared).length;
}
