import 'package:appambit_sdk_push_notifications/appambit_sdk_push_notifications.dart';

/// AppAmbit push. The cloud sends "New handoff from Ana" and the manager's overdue alert; the app
/// registers, asks once (after creating or joining) and opens the handoff when a notification is tapped.
abstract interface class PushService {
  Future<void> start();
  Future<bool> requestPermission();
  void onOpened(void Function(Map<String, String> data) handler);
}

class AppAmbitPushService implements PushService {
  AppAmbitPushService();

  void Function(Map<String, String> data)? _handler;
  Map<String, String>? _launchedFrom;

  @override
  Future<void> start() async {
    // The native start replays the tap that launched the app right away, and the plugin drops it unless a
    // Dart listener is already set. So listen first and keep that tap until the app asks for it (onOpened).
    PushNotificationsSdk.setOpenedListener((p) => _deliver(p.data ?? const {}));
    try {
      await PushNotificationsSdk.start();
      // Android boots push with delivery off; turn it on whenever permission is granted (safe to repeat).
      if (await PushNotificationsSdk.hasNotificationPermission()) {
        await PushNotificationsSdk.setNotificationsEnabled(true);
      }
    } catch (_) {
      // No push credentials on this build: handoffs still work, the lists refresh every 5 seconds.
    }
  }

  void _deliver(Map<String, String> data) {
    final handler = _handler;
    if (handler == null) {
      _launchedFrom = data;
    } else {
      handler(data);
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await PushNotificationsSdk.requestNotificationPermission();
      final granted = await PushNotificationsSdk.hasNotificationPermission();
      if (granted) await PushNotificationsSdk.setNotificationsEnabled(true);
      return granted;
    } catch (_) {
      return false;
    }
  }

  /// Also gets, right away, the tap that launched the app.
  @override
  void onOpened(void Function(Map<String, String> data) handler) {
    _handler = handler;
    final launchedFrom = _launchedFrom;
    _launchedFrom = null;
    if (launchedFrom != null) handler(launchedFrom);
  }
}
