import 'core/appambit/analytics.dart';
import 'core/appambit/cloud_service.dart';
import 'core/appambit/diagnostics.dart';
import 'core/appambit/push_service.dart';
import 'core/local_store.dart';
import 'features/handoffs/data/handoffs_repository.dart';
import 'features/items/data/items_repository.dart';
import 'features/start/business_session.dart';
import 'features/start/data/business_repository.dart';

/// Everything the screens need, built once in main.dart (and with fakes in tests).
class AppServices {
  AppServices({
    required this.cloud,
    required this.analytics,
    required this.diagnostics,
    required this.push,
    required this.store,
    required this.platform,
    required this.share,
  }) : businesses = BusinessRepository(cloud: cloud, store: store, platform: platform),
       handoffs = HandoffsRepository(cloud: cloud, store: store),
       items = ItemsRepository(cloud: cloud, store: store) {
    session = BusinessSession(store: store, businesses: businesses);
  }

  final CloudService cloud;
  final Analytics analytics;
  final Diagnostics diagnostics;
  final PushService push;
  final LocalStore store;
  final String platform;

  /// The system share sheet ("Share" on Business created).
  final Future<void> Function(String text) share;

  final BusinessRepository businesses;
  final HandoffsRepository handoffs;
  final ItemsRepository items;
  late final BusinessSession session;

  /// Asks for notifications once, after creating or joining (spec §7.3).
  Future<void> askPushOnce() async {
    if (store.askedPush) return;
    await store.markAskedPush();
    await push.requestPermission();
  }
}
