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

/// One Cloud Code request (the SDK in the app; a fake in tests).
typedef CloudSend = Future<CloudCodeResponse> Function(String function, Map<String, dynamic> body, Duration timeout);

class AppAmbitCloudService implements CloudService {
  AppAmbitCloudService({CloudSend? send}) : _sdk = send ?? _viaSdk;

  final CloudSend _sdk;

  static Future<CloudCodeResponse> _viaSdk(String function, Map<String, dynamic> body, Duration timeout) =>
      CloudCode.call(function, body: body, timeout: timeout).future;

  /// Writing a handoff waits for its pushes (~8–10 s each, the other platform through the relay). The
  /// functions allow 30 s; the phone waits a bit longer.
  static const _timeout = Duration(seconds: 40);

  /// Everything else answers in about 1 s. AppAmbit sometimes hangs a call until its 15–30 s timeout when
  /// another call is using the database at the same moment (cloud_functions/README.md); the same call sent
  /// again right away goes through. So these give up at 10 s and are sent once more.
  static const _quickTimeout = Duration(seconds: 10);

  /// Calls that are safe to send twice: reads, and writes the cloud makes idempotent (Received and closing
  /// an item answer the same the second time; joining updates the member). Creating a business is not
  /// (it would make two), and writing a handoff waits for its pushes, so those two keep the long timeout.
  static bool _repeatable(String function, Map<String, dynamic> body) =>
      !((function == 'business' || function == 'handoff') && body['action'] == 'create');

  static const _hangCodes = {CloudCodeErrorCode.timedOut, CloudCodeErrorCode.http};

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
    final repeatable = _repeatable(function, body);
    var sentAgain = false;
    for (var attempt = 1; ; attempt++) {
      try {
        return await _sdk(function, body, repeatable ? _quickTimeout : _timeout);
      } on CloudCodeError catch (e) {
        if (repeatable && !sentAgain && _hangCodes.contains(e.code)) {
          sentAgain = true;
          continue;
        }
        if (!_noTokenYet(e) || attempt >= 4) rethrow;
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
