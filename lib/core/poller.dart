import 'dart:async';

import 'package:flutter/widgets.dart';

/// "Live" without sockets (spec §2 rule 10): calls [onTick] every 5 seconds while [isVisible] says
/// the screen is the one on top, and once more when the app comes back to the foreground.
class Poller with WidgetsBindingObserver {
  Poller({required this.onTick, required this.isVisible, this.every = const Duration(seconds: 5)});

  final Future<void> Function() onTick;
  final bool Function() isVisible;
  final Duration every;
  Timer? _timer;
  bool _running = false;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(every, (_) => _tick());
  }

  /// One reload at a time: while the cloud is slow (a call can take up to 40 s) the ticks are skipped
  /// instead of piling up behind it and all going out at once when it answers.
  Future<void> _tick() async {
    if (_running || !isVisible()) return;
    _running = true;
    try {
      await onTick();
    } catch (_) {
      // The controller shows its own failure; the next tick tries again.
    } finally {
      _running = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_tick());
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
