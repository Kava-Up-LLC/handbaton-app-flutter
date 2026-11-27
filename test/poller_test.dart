import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/core/poller.dart';

void main() {
  testWidgets('a reload still running is not stacked: the next ones wait until it ends', (tester) async {
    var calls = 0;
    var pending = Completer<void>();
    final poller = Poller(
      isVisible: () => true,
      onTick: () {
        calls++;
        return pending.future;
      },
    )..start();

    // The cloud hangs for 40 s: one call, not eight.
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 35));
    expect(calls, 1);

    // It answers: the next tick reloads again.
    pending.complete();
    pending = Completer<void>();
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 2);
    poller.dispose();
  });

  testWidgets('a reload that fails does not stop the next ones', (tester) async {
    var calls = 0;
    final poller = Poller(
      isVisible: () => true,
      onTick: () async {
        calls++;
        throw StateError('offline');
      },
    )..start();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 2);
    poller.dispose();
  });
}
