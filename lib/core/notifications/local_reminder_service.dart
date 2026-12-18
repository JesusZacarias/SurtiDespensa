import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:surtidespensa/core/notifications/reminder_service.dart';
import 'package:surtidespensa/features/catalog/models/product.dart';
import 'package:surtidespensa/features/shopping/models/shopping_list.dart';

/// Implementación local, sin servidor ni conexión a internet.
///
/// Los avisos se vuelven a calcular después de cada cambio de compra. Por eso,
/// al marcar un producto como comprado su recordatorio desaparece.
class LocalReminderService implements ReminderService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'pending_products',
    'Productos pendientes',
    channelDescription: 'Avisos de productos necesarios para el plan activo',
    importance: Importance.high,
    priority: Priority.high,
  );

  @override
  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, badge: true, sound: true) ??
        true;
  }

  @override
  Future<void> scheduleFor(ShoppingList list) async {
    await cancelFor(list.id);
    final now = tz.TZDateTime.now(tz.local);
    var index = 0;
    final pending = list.items.where((value) => !value.isResolved).toList();
    for (final item in pending.where(
      (value) => value.productType == ProductType.food,
    )) {
      final baseDate = item.neededBy ?? list.endDate;
      final scheduled = tz.TZDateTime(
        tz.local,
        baseDate.year,
        baseDate.month,
        baseDate.day,
        9,
      );
      if (scheduled.isAfter(now)) {
        await _schedule(
          id: _id(list.id, index++),
          date: scheduled,
          title: 'Pendiente: ${item.name}',
          body: 'Lo necesitarás hoy para una comida planeada.',
          payload: list.id,
        );
      }
    }

    // Un solo resumen diario evita crear una alarma por cada artículo del
    // hogar. Al abrir o modificar la lista se recalcula el número pendiente.
    final householdCount = pending
        .where((value) => value.productType != ProductType.food)
        .length;
    if (householdCount > 0) {
      var day = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 1));
      while (!day.isAfter(list.endDate)) {
        final daily = tz.TZDateTime(tz.local, day.year, day.month, day.day, 18);
        if (daily.isAfter(now)) {
          await _schedule(
            id: _id(list.id, index++),
            date: daily,
            title: 'Compra pendiente',
            body: '$householdCount artículos del hogar siguen pendientes.',
            payload: list.id,
          );
        }
        day = day.add(const Duration(days: 1));
      }
    }
  }

  Future<void> _schedule({
    required int id,
    required tz.TZDateTime date,
    required String title,
    required String body,
    required String payload,
  }) => _plugin.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: date,
    notificationDetails: const NotificationDetails(android: _channel),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    payload: payload,
  );

  @override
  Future<void> cancelFor(String _) async {
    // El MVP solo permite un plan abierto, por lo que todos los avisos activos
    // pertenecen a esa compra. Una sola llamada evita 250 cruces de plataforma.
    await _plugin.cancelAll();
  }

  int _id(String listId, int index) => _baseId(listId) + index;
  int _baseId(String value) =>
      value.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x3fffffff) %
      max(1, 0x3fffffff - 300);
}
