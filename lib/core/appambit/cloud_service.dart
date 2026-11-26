import 'dart:convert';

import 'package:appambit_sdk_flutter/appambit_cloud_code.dart';
import 'package:flutter/foundation.dart';

import '../errors.dart';

/// AppAmbit Cloud Code: business, handoff, receive, items. The phone never touches the database —
/// this is the only way in or out (AGENTS.md rule 4).
abstract interface class CloudService {
  /// Calls [function] and gives back its answer, or throws [AppFailure] (with the whole answer in
  /// `data` when the function said `{ ok: false, error }`).
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> body);
}

class AppAmbitCloudService implements CloudService {
  AppAmbitCloudService();

  /// Writing a handoff waits for its pushes (~8–10 s each, the other platform through the relay), and
  /// a list call can send the overdue alert. The functions allow 30 s; the phone waits a bit longer.
  static const _timeout = Duration(seconds: 40);

  /// Cloud Code calls go out one at a time. Several at once never come back — parallel calls all
  /// hit the timeout on a real device (seen in Foodmorrow, 2026-11-24).
  Future<void> _inFlight = Future<void>.value();

  static const _networkCodes = {
    CloudCodeErrorCode.networkUnavailable,
    CloudCodeErrorCode.timedOut,
    CloudCodeErrorCode.transport,
    CloudCodeErrorCode.http,
  };

  @override
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> body) {
    final mine = _inFlight.then((_) => _call(function, body));
    // The queue must keep moving even when a call fails.
    _inFlight = mine.then((_) {}, onError: (_) {});
    return mine;
  }

  /// On a fresh install the SDK may not have its consumer token yet, and the first call fails with
  /// "Consumer token unavailable" before anything is sent (Porchtill, Android emulator, 2026-11-25).
  /// Nothing reached the cloud, so trying again is safe even for a write.
  static bool _noTokenYet(CloudCodeError e) => e.message.contains('Consumer token unavailable');

  Future<CloudCodeResponse> _send(String function, Map<String, dynamic> body) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await CloudCode.call(function, body: body, timeout: _timeout).future;
      } on CloudCodeError catch (e) {
        if (!_noTokenYet(e) || attempt == 4) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
  }

  Future<Map<String, dynamic>> _call(String function, Map<String, dynamic> body) async {
    final CloudCodeResponse response;
    try {
      response = await _send(function, body);
    } on CloudCodeError catch (e) {
      if (kDebugMode) debugPrint('Cloud Code $function failed: ${e.code} — ${e.message}');
      throw AppFailure(_networkCodes.contains(e.code) ? FailureKind.noConnection : FailureKind.unexpected, e);
    } catch (e) {
      if (kDebugMode) debugPrint('Cloud Code $function failed: ${e.runtimeType} — $e');
      // Anything we can't name is treated as "the cloud is not reachable": the screen offers Retry.
      throw AppFailure(FailureKind.noConnection, e);
    }

    final data = response.data is String ? jsonDecode(response.data! as String) : response.data;
    if (data is! Map) throw AppFailure(FailureKind.unexpected, 'Unexpected answer from $function');
    final map = Map<String, dynamic>.from(data);
    if (map['ok'] != true) throw AppFailure.fromCode(map['error'] as String?, map);
    return map;
  }
}
