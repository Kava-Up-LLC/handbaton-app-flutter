import 'package:flutter/foundation.dart';

import 'errors.dart';

/// What every screen that reads from the cloud has in common: it is loading, it failed, or it has
/// something to show. Controllers extend this and fill in [fetch]; views use `ListenableBuilder`.
///
/// Online only (spec §7.4): a failure is the alert banner with Retry over skeletons, nothing cached.
abstract class LoadableController extends ChangeNotifier {
  bool _loading = true;
  bool _loaded = false;
  AppFailure? _failure;
  bool _disposed = false;
  bool _fetching = false;
  bool _again = false;

  /// True only until the first answer: later refreshes are quiet (no spinner, DESIGN.md §7).
  bool get loading => _loading;
  bool get loaded => _loaded;
  AppFailure? get failure => _failure;
  bool get disposed => _disposed;

  /// Reads everything this screen needs. Throws [AppFailure] when it can't.
  @protected
  Future<void> fetch();

  /// The first load, or Retry: skeletons until it answers.
  Future<void> load() async {
    _loading = true;
    _failure = null;
    notify();
    await _run();
  }

  /// A quiet read (the 5-second refresh, after a write). When a read is already on its way, one more
  /// runs right after it, so what is shown always matches the latest state.
  Future<void> refresh() => _run();

  Future<void> _run() async {
    if (_fetching) {
      _again = true;
      return;
    }
    _fetching = true;
    try {
      await fetch();
      _failure = null;
      _loaded = true;
    } on AppFailure catch (e) {
      _failure = e;
    } catch (e) {
      _failure = AppFailure(FailureKind.unexpected, e);
    } finally {
      _fetching = false;
      _loading = false;
      notify();
    }
    if (_again && !_disposed) {
      _again = false;
      await _run();
    }
  }

  /// Shows the banner for a failed write.
  @protected
  void fail(Object e) {
    _failure = e is AppFailure ? e : AppFailure(FailureKind.unexpected, e);
    notify();
  }

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
