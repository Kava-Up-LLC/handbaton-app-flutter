import '../../../core/appambit/cloud_service.dart';
import '../../../core/local_store.dart';
import '../handoff_draft.dart';
import 'handoff.dart';

/// What the Handoffs tab shows: the list, the counts for the manager's filter and the For you card.
class HandoffList {
  const HandoffList({required this.handoffs, required this.all, required this.notReceived, this.forMe});

  final List<Handoff> handoffs;
  final int all;
  final int notReceived;
  final Handoff? forMe;
}

/// The `handoff` and `receive` Cloud Code functions.
class HandoffsRepository {
  HandoffsRepository({required this.cloud, required this.store});

  final CloudService cloud;
  final LocalStore store;

  Map<String, dynamic> get _base => {'device_id': store.deviceId, 'business_id': store.businessId};

  Future<HandoffList> list({bool notReceivedOnly = false}) async {
    final r = await cloud.call('handoff', {
      ..._base,
      'action': 'list',
      'filter': notReceivedOnly ? 'not_received' : 'all',
    });
    final counts = Map<String, dynamic>.from(r['counts'] as Map? ?? const {});
    final forMe = r['for_me'];
    return HandoffList(
      handoffs: [for (final h in r['handoffs'] as List) Handoff.fromJson(Map<String, dynamic>.from(h as Map))],
      all: (counts['all'] as num?)?.toInt() ?? 0,
      notReceived: (counts['not_received'] as num?)?.toInt() ?? 0,
      forMe: forMe is Map ? Handoff.fromJson(Map<String, dynamic>.from(forMe)) : null,
    );
  }

  Future<Handoff> get(String handoffId) async {
    final r = await cloud.call('handoff', {..._base, 'action': 'get', 'handoff_id': handoffId});
    return Handoff.fromJson(Map<String, dynamic>.from(r['handoff'] as Map));
  }

  /// Sends the handoff; the cloud notifies everyone else. Throws `AppFailure`.
  Future<Handoff> create(HandoffDraft d) async {
    final r = await cloud.call('handoff', {
      ..._base,
      'action': 'create',
      'handoff_id': d.id,
      'from_shift': d.from.key,
      'to_shift': d.to.key,
      'note': d.cleanNote,
      'incident': d.incident,
      'items': d.cleanItems,
    });
    return Handoff.fromJson({...Map<String, dynamic>.from(r['handoff'] as Map), 'sent_to': r['sent_to']});
  }

  /// Received, once. Throws `AppFailure` (alreadyReceived carries `received_by_name`, ownHandoff).
  Future<Handoff> receive(String handoffId) async {
    final r = await cloud.call('receive', {..._base, 'handoff_id': handoffId});
    return Handoff.fromJson(Map<String, dynamic>.from(r['handoff'] as Map));
  }
}
