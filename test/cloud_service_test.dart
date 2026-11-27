import 'package:appambit_sdk_flutter/appambit_cloud_code.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/core/appambit/cloud_service.dart';
import 'package:handbaton_app/core/errors.dart';

/// A fake SDK: answers from a script, one entry per request, and records each request's timeout.
class ScriptedSend {
  ScriptedSend(this.script);

  final List<Object> script; // a Map answer, or a CloudCodeError to throw
  final timeouts = <Duration>[];

  Future<CloudCodeResponse> call(String function, Map<String, dynamic> body, Duration timeout) async {
    timeouts.add(timeout);
    final next = script.removeAt(0);
    if (next is CloudCodeError) throw next;
    return CloudCodeResponse(data: next, statusCode: 200, requestId: 'r', headers: const {});
  }
}

const hung = CloudCodeError(code: CloudCodeErrorCode.http, message: 'Cloud Code returned HTTP 500.', statusCode: 500);
const tooSlow = CloudCodeError(code: CloudCodeErrorCode.timedOut, message: 'timed out');
const ok = {'ok': true};

void main() {
  test('a list that hangs is sent once more, with the 10 s timeout, and the second answer is used', () async {
    final send = ScriptedSend([hung, ok]);
    final cloud = AppAmbitCloudService(send: send.call);
    expect(await cloud.call('handoff', {'action': 'list'}), ok);
    expect(send.timeouts, [const Duration(seconds: 10), const Duration(seconds: 10)]);
  });

  test('Received that timed out is sent once more (the cloud answers the same the second time)', () async {
    final send = ScriptedSend([tooSlow, ok]);
    expect(await AppAmbitCloudService(send: send.call).call('receive', {'handoff_id': 'x'}), ok);
    expect(send.timeouts.length, 2);
  });

  test('only once: two hangs in a row show "No connection"', () async {
    final send = ScriptedSend([hung, hung]);
    final f = AppAmbitCloudService(send: send.call).call('items', {'action': 'list'});
    await expectLater(f, throwsA(isA<AppFailure>().having((e) => e.kind, 'kind', FailureKind.noConnection)));
    expect(send.timeouts.length, 2);
  });

  test('writing a handoff or creating a business is never sent twice, and waits the long timeout', () async {
    for (final function in ['handoff', 'business']) {
      final send = ScriptedSend([hung]);
      final f = AppAmbitCloudService(send: send.call).call(function, {'action': 'create'});
      await expectLater(f, throwsA(isA<AppFailure>()));
      expect(send.timeouts, [const Duration(seconds: 40)], reason: function);
    }
  });
}
