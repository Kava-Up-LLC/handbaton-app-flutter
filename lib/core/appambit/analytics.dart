import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';

/// The usage events of spec §8. No names or note text in properties.
abstract final class Events {
  static const businessCreated = 'business_created';
  static const businessJoined = 'business_joined';
  static const handoffSent = 'handoff_sent';
  static const handoffReceived = 'handoff_received';
  static const itemClosed = 'item_closed';
  static const pushOpened = 'push_opened';
  static const managerFilterUsed = 'manager_filter_used';
}

abstract interface class Analytics {
  void track(String event, [Map<String, String> properties]);
}

class AppAmbitAnalytics implements Analytics {
  const AppAmbitAnalytics();

  @override
  void track(String event, [Map<String, String> properties = const {}]) {
    AppAmbitSdk.trackEvent(event, properties).catchError((_) {});
  }
}

/// For tests: remembers what was tracked.
class RecordingAnalytics implements Analytics {
  final events = <(String, Map<String, String>)>[];

  @override
  void track(String event, [Map<String, String> properties = const {}]) => events.add((event, properties));
}
