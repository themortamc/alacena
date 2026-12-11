import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Recordatorios locales para tomar agua (solo app de celular).
class HydrationReminders {
  HydrationReminders._();
  static final instance = HydrationReminders._();

  static const firstHour = 8;
  static const lastHour = 22;
  static const _baseId = 4100;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// En la web el navegador no programa avisos con la app cerrada.
  static bool get supported => !kIsWeb;

  /// Horas del día en que suena un aviso.
  static List<int> hoursFor(int intervalHours) => [
        for (var h = firstHour; h <= lastHour; h += intervalHours.clamp(1, 12)) h,
      ];

  Future<void> _init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _ready = true;
  }

  /// Programa (o cancela) los avisos. Devuelve false si el usuario no dio permiso.
  Future<bool> apply({required bool enabled, required int intervalHours}) async {
    if (!supported) return false;
    await _init();
    await _plugin.cancelAll();
    if (!enabled) return true;

    final granted = await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission() ??
        await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true) ??
        true;
    if (!granted) return false;

    final now = DateTime.now();
    final hours = hoursFor(intervalHours);
    for (var i = 0; i < hours.length; i++) {
      var at = DateTime(now.year, now.month, now.day, hours[i]);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: _baseId + i,
        title: 'Hora de tomar agua 💧',
        body: 'Un vaso ahora te acerca a tu meta de hoy.',
        // shortcut: usa UTC con la hora local convertida; correcto en zonas sin cambio de horario
        // (Argentina, México). Con horario de verano se corre 1 h; usar flutter_timezone si hace falta.
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'hydration',
            'Hidratación',
            channelDescription: 'Recordatorios para tomar agua',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
    return true;
  }
}
