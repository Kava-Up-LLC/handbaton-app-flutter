import '../../../core/appambit/cloud_service.dart';
import '../../../core/local_store.dart';
import '../../handoffs/data/handoff.dart';

/// The `items` Cloud Code function: the open items (carried over) and the ones closed in the last day.
class ItemsRepository {
  ItemsRepository({required this.cloud, required this.store});

  final CloudService cloud;
  final LocalStore store;

  Map<String, dynamic> get _base => {'device_id': store.deviceId, 'business_id': store.businessId};

  Future<({List<PendingItem> open, List<PendingItem> closed})> list() async {
    final r = await cloud.call('items', {..._base, 'action': 'list'});
    List<PendingItem> read(Object? l) => [
      for (final i in (l as List?) ?? const []) PendingItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ];
    return (open: read(r['open']), closed: read(r['closed_today']));
  }

  /// Closes an item, once. Throws `AppFailure` (alreadyClosed carries the item).
  Future<PendingItem> close(String itemId) async {
    final r = await cloud.call('items', {..._base, 'action': 'close', 'item_id': itemId});
    return PendingItem.fromJson(Map<String, dynamic>.from(r['item'] as Map));
  }
}
