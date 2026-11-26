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

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(every, (_) => _tick());
  }

  void _tick() {
    if (isVisible()) unawaited(onTick());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
