import 'package:surtidespensa/features/shopping/models/shopping_list.dart';

/// Puerto de recordatorios. El dominio no conoce plugins ni Android.
abstract interface class ReminderService {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> scheduleFor(ShoppingList list);
  Future<void> cancelFor(String listId);
}

class NoOpReminderService implements ReminderService {
  const NoOpReminderService();
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> scheduleFor(ShoppingList list) async {}
  @override
  Future<void> cancelFor(String listId) async {}
}
