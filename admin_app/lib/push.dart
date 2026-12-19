part of 'main.dart';

/// Системные уведомления в шторке Android.
///
/// Серверного push без Firebase не сделать, поэтому приложение само
/// спрашивает сервер: раз в минуту, пока открыто, и раз в 15 минут через
/// WorkManager, когда закрыто. Курсор последнего события хранится в
/// настройках, так что одно и то же событие показывается один раз.
class AlertsPush {
  static const _channelId = 'alphavpn_admin_alerts';
  static const _cursorKey = 'alerts_cursor';
  static const _tokenKey = 'admin_access_token';
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// Android 13+ спрашивает разрешение один раз; повторный вызов безопасен.
  static Future<void> askPermission() async {
    try {
      await init();
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {
      // Без разрешения события остаются в ленте внутри приложения.
    }
  }

  static Future<void> show(String title, String body, int id) async {
    await init();
    await _plugin.show(
      id: id,
      title: title,
      body: body.isEmpty ? null : body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'События админки',
          channelDescription: 'Ноды, тикеты, платежи и проверки клиентов',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  /// Забирает события после сохранённого курсора и показывает их в шторке.
  /// Возвращает число непрочитанных и число новых событий.
  static Future<({int unread, int fresh})> poll({String? token, bool notify = true}) async {
    final auth = token ?? await const FlutterSecureStorage().read(key: _tokenKey);
    if (auth == null || auth.isEmpty) return (unread: 0, fresh: 0);
    final prefs = await SharedPreferences.getInstance();
    final cursor = prefs.getInt(_cursorKey);
    final data = await Api(auth).get('/api/admin/mobile/alerts/latest?after=${cursor ?? -1}');
    if (data is! Map) return (unread: 0, fresh: 0);
    final unread = data['unread'] is num ? (data['unread'] as num).toInt() : 0;
    final next = data['cursor'] is num ? (data['cursor'] as num).toInt() : cursor;
    final items = asMaps(data);
    if (cursor != null && notify) {
      for (final item in items) {
        final seq = item['seq'];
        try {
          await show(
            '${item['title'] ?? 'Событие админки'}',
            '${item['body'] ?? ''}',
            seq is num ? seq.toInt() : item.hashCode,
          );
        } catch (_) {
          // Одно событие не должно блокировать остальные и сдвиг курсора:
          // иначе сбой показа замораживает уведомления навсегда.
        }
      }
    }
    if (next != null) await prefs.setInt(_cursorKey, next);
    return (unread: unread, fresh: cursor == null ? 0 : items.length);
  }
}

/// Точка входа WorkManager: отдельный изолят, плагины регистрируются вручную.
@pragma('vm:entry-point')
void alertsBackgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    try {
      await AlertsPush.poll();
    } catch (_) {
      // Фоновая задача не должна падать: WorkManager повторит попытку.
    }
    return true;
  });
}

/// Регистрирует периодический опрос. Минимальный интервал Android — 15 минут.
Future<void> startAlertsBackground() async {
  try {
    await Workmanager().initialize(alertsBackgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      'alerts-poll',
      'alerts-poll',
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  } catch (_) {
    // Без фонового опроса лента и опрос при открытом приложении работают.
  }
}
