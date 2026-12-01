import 'package:handbaton_app/app_services.dart';
import 'package:handbaton_app/core/appambit/analytics.dart';
import 'package:handbaton_app/core/appambit/cloud_service.dart';
import 'package:handbaton_app/core/appambit/diagnostics.dart';
import 'package:handbaton_app/core/appambit/push_service.dart';
import 'package:handbaton_app/core/errors.dart';
import 'package:handbaton_app/core/local_store.dart';

const me = 'device-test-0001';
const bizId = 'biz-00000001';
const bizCode = 'K4M7TR';

/// A tiny stand-in for the Cloud Code functions, with the same answers, in memory.
class FakeCloud implements CloudService {
  FakeCloud({this.myName = 'Luis', this.myRole = 'staff'});

  final String myName;
  final String myRole;
  bool offline = false;

  /// The cloud saves the handoff but the phone never hears back (the 40 s timeout).
  bool timeOutAfterSave = false;
  final calls = <String>[];
  final handoffs = <Map<String, dynamic>>[];
  final items = <Map<String, dynamic>>[];
  final members = <Map<String, dynamic>>[
    {'name': 'Marta', 'role': 'manager'},
    {'name': 'Ana', 'role': 'staff'},
  ];

  /// Handoff ids someone else confirmed on another phone a second before me, by name.
  final receivedElsewhere = <String, String>{};

  /// A handoff written by someone else (or by me with [byMe]).
  Map<String, dynamic> addHandoff({
    String? id,
    String author = 'Ana',
    bool byMe = false,
    String from = 'night',
    String to = 'morning',
    String note = 'Freezer 2 alarm went off at 3:10. Reset it, temp back to -18 °C. Tech is coming at 10.',
    bool incident = false,
    String status = 'waiting',
    int minutes = 3,
    String? receivedBy,
    DateTime? createdAt,
    List<String> pending = const [],
  }) {
    id ??= 'handoff-${handoffs.length + 1}'.padRight(12, '0');
    final h = <String, dynamic>{
      'id': id,
      'from_shift': from,
      'to_shift': to,
      'note': note,
      'incident': incident,
      'author_name': byMe ? myName : author,
      'by_me': byMe,
      'created_at': (createdAt ?? DateTime.now().subtract(Duration(minutes: minutes))).toUtc().toIso8601String(),
      'status': receivedBy != null ? 'received' : status,
      'minutes_waiting': minutes,
      'received_by_name': receivedBy,
      'received_by_me': false,
      'received_at': receivedBy == null ? null : DateTime.now().toUtc().toIso8601String(),
      'items_open': pending.length,
    };
    handoffs.insert(0, h);
    for (var i = 0; i < pending.length; i++) {
      items.add({
        'id': 'item-${items.length + 1}'.padRight(12, '0'),
        'text': pending[i],
        'handoff_id': id,
        'from_shift': from,
        'to_shift': to,
        'author_name': h['author_name'],
        'carried': 0,
        'closed_by_name': null,
        'closed_at': null,
      });
    }
    return h;
  }

  Map<String, dynamic> _withItems(Map<String, dynamic> h) => {
    ...h,
    'items_open': items.where((i) => i['handoff_id'] == h['id'] && i['closed_at'] == null).length,
    'items': [
      for (final i in items)
        if (i['handoff_id'] == h['id']) i,
    ],
  };

  @override
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> body) async {
    calls.add('$function:${body['action'] ?? ''}');
    if (offline) throw const AppFailure(FailureKind.noConnection);
    switch (function) {
      case 'business':
        switch (body['action']) {
          case 'create':
            return {'ok': true, 'business_id': bizId, 'code': bizCode};
          case 'peek':
            if (body['code'] != bizCode) throw AppFailure.fromCode('NOT_FOUND');
            return {'ok': true, 'name': 'Corner Café', 'created_by_name': 'Marta', 'members': 5};
          case 'join':
            return {'ok': true, 'business_id': bizId};
          case 'get':
            return {
              'ok': true,
              'business': {'id': bizId, 'name': 'Corner Café', 'code': bizCode},
              'me': {'name': myName, 'role': myRole},
              'members': [
                ...members,
                {'name': myName, 'role': myRole},
              ],
            };
        }
      case 'handoff':
        switch (body['action']) {
          case 'create':
            final saved = handoffs.where((h) => h['id'] == body['handoff_id']).firstOrNull;
            if (saved != null) {
              return {'ok': true, 'handoff': _withItems(saved), 'notified': 0, 'failed': 0, 'sent_to': members.length};
            }
            final h = addHandoff(
              id: body['handoff_id'] as String?,
              byMe: true,
              from: body['from_shift'] as String,
              to: body['to_shift'] as String,
              note: body['note'] as String,
              incident: body['incident'] == true,
              minutes: 0,
              pending: List<String>.from(body['items'] as List),
            );
            if (timeOutAfterSave) throw const AppFailure(FailureKind.noConnection);
            return {
              'ok': true,
              'handoff': _withItems(h),
              'notified': members.length,
              'failed': 0,
              'sent_to': members.length,
            };
          case 'list':
            final notReceived = body['filter'] == 'not_received';
            final list = [
              for (final h in handoffs)
                if (!notReceived || h['status'] == 'not_received') _withItems(h)..remove('items'),
            ];
            final forMe = handoffs.where((h) => h['by_me'] != true && h['status'] != 'received').firstOrNull;
            return {
              'ok': true,
              'handoffs': list,
              'counts': {
                'all': handoffs.length,
                'not_received': handoffs.where((h) => h['status'] == 'not_received').length,
              },
              'for_me': forMe == null ? null : (_withItems(forMe)..remove('items')),
            };
          case 'get':
            final h = handoffs.where((h) => h['id'] == body['handoff_id']).firstOrNull;
            if (h == null) throw AppFailure.fromCode('NOT_FOUND');
            return {'ok': true, 'handoff': _withItems(h)};
        }
      case 'receive':
        final h = handoffs.firstWhere((h) => h['id'] == body['handoff_id']);
        if (h['by_me'] == true) throw AppFailure.fromCode('OWN_HANDOFF', {'ok': false, 'error': 'OWN_HANDOFF'});
        final other = receivedElsewhere[h['id']];
        if (other != null && h['status'] != 'received') {
          h.addAll({
            'status': 'received',
            'received_by_name': other,
            'received_at': DateTime.now().toUtc().toIso8601String(),
          });
        }
        if (h['status'] == 'received') {
          throw AppFailure.fromCode('ALREADY_RECEIVED', {
            'ok': false,
            'error': 'ALREADY_RECEIVED',
            'received_by_name': h['received_by_name'],
            'received_at': h['received_at'],
          });
        }
        h.addAll({
          'status': 'received',
          'received_by_name': myName,
          'received_by_me': true,
          'received_at': DateTime.now().toUtc().toIso8601String(),
        });
        return {'ok': true, 'handoff': _withItems(h)..remove('items')};
      case 'items':
        switch (body['action']) {
          case 'list':
            return {
              'ok': true,
              'open': [
                for (final i in items.reversed)
                  if (i['closed_at'] == null) i,
              ],
              'closed_today': [
                for (final i in items)
                  if (i['closed_at'] != null) i,
              ],
            };
          case 'close':
            final i = items.firstWhere((i) => i['id'] == body['item_id']);
            if (i['closed_at'] != null) {
              throw AppFailure.fromCode('ALREADY_CLOSED', {'ok': false, 'error': 'ALREADY_CLOSED', 'item': i});
            }
            i.addAll({'closed_by_name': myName, 'closed_at': DateTime.now().toUtc().toIso8601String()});
            return {'ok': true, 'item': i};
        }
    }
    throw AppFailure(FailureKind.unexpected, function);
  }
}

class FakeDiagnostics implements Diagnostics {
  int crashes = 0;
  @override
  void testCrash() => crashes++;
}

class FakePush implements PushService {
  FakePush({this.launchedFrom});

  /// The notification that launched the app: like the plugin, handed over as soon as the listener is set.
  final Map<String, String>? launchedFrom;
  int asked = 0;
  void Function(Map<String, String>)? opened;

  @override
  Future<void> start() async {}

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }

  @override
  void onOpened(void Function(Map<String, String> data) handler) {
    opened = handler;
    if (launchedFrom != null) handler(launchedFrom!);
  }
}

AppServices fakeServices(
  FakeCloud cloud, {
  bool inBusiness = true,
  RecordingAnalytics? analytics,
  FakeDiagnostics? diagnostics,
  FakePush? push,
  MemoryStore? store,
}) => AppServices(
  cloud: cloud,
  analytics: analytics ?? RecordingAnalytics(),
  diagnostics: diagnostics ?? FakeDiagnostics(),
  push: push ?? FakePush(),
  store:
      store ??
      (inBusiness
          ? MemoryStore(
              deviceId: me,
              businessId: bizId,
              businessName: 'Corner Café',
              businessCode: bizCode,
              myName: cloud.myName,
              myRole: cloud.myRole,
              askedPush: true,
            )
          : MemoryStore(deviceId: me)),
  platform: 'ios',
  share: (_) async {},
);
