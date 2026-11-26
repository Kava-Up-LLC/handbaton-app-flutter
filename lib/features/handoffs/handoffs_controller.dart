import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/loadable.dart';
import '../../core/time_format.dart';
import '../start/business_session.dart';
import 'data/handoff.dart';
import 'data/handoffs_repository.dart';
import 'receive_outcome.dart';

/// The Handoffs tab (F2–F4, F6): the For you card with Received, Today / Earlier, the manager's
/// All / Not received filter. Reloads every 5 seconds while on screen (spec §2 rule 10).
class HandoffsController extends LoadableController {
  HandoffsController({required this.repository, required this.session, required this.analytics});

  final HandoffsRepository repository;
  final BusinessSession session;
  final Analytics analytics;

  HandoffList? _list;
  bool notReceivedOnly = false;

  /// The handoff being confirmed right now (its Received button shows a spinner).
  String? receivingId;

  /// The one I just confirmed: it stays on top with "Received by you · 7:04 am" (design/screens/10)
  /// until a new handoff for me comes in.
  Handoff? justReceived;

  int _ticks = 0;

  int get countAll => _list?.all ?? 0;
  int get countNotReceived => _list?.notReceived ?? 0;
  bool get isEmpty => loaded && (_list?.handoffs.isEmpty ?? true) && !notReceivedOnly;

  /// The big card on top: the newest handoff someone else wrote that nobody confirmed — or the one I
  /// just confirmed. Hidden while the manager filters "Not received".
  Handoff? get topCard {
    if (notReceivedOnly) return null;
    return _list?.forMe ?? justReceived;
  }

  List<Handoff> get _rest {
    final skip = topCard?.id;
    return [
      for (final h in _list?.handoffs ?? const <Handoff>[])
        if (h.id != skip) h,
    ];
  }

  /// Managers see the not-received handoffs first, in red (HU-07).
  List<Handoff> get pinned => session.isManager && !notReceivedOnly
      ? [
          for (final h in _rest)
            if (h.notReceived) h,
        ]
      : const [];

  List<Handoff> get today {
    final skip = {for (final h in pinned) h.id};
    return [
      for (final h in _rest)
        if (!skip.contains(h.id) && TimeFormat.isToday(h.createdAt)) h,
    ];
  }

  List<Handoff> get earlier {
    final skip = {for (final h in pinned) h.id};
    return [
      for (final h in _rest)
        if (!skip.contains(h.id) && !TimeFormat.isToday(h.createdAt)) h,
    ];
  }

  @override
  Future<void> fetch() async {
    // The header (and this phone's push address) every 30 seconds; the list every time.
    if (_ticks % 6 == 0 || session.members.isEmpty) await session.refresh();
    _ticks++;
    final list = await repository.list(notReceivedOnly: notReceivedOnly);
    _list = list;
    if (list.forMe != null && list.forMe!.id != justReceived?.id) justReceived = null;
  }

  /// The manager's chips: All · 14 / Not received · 1.
  Future<void> setNotReceivedOnly(bool v) async {
    if (v == notReceivedOnly) return;
    notReceivedOnly = v;
    analytics.track(Events.managerFilterUsed, {'filter': v ? 'not_received' : 'all'});
    notify();
    await refresh();
  }

  Future<ReceiveOutcome> receive(Handoff h) async {
    if (receivingId != null) return ReceiveFailed(const AppFailure(FailureKind.unexpected, 'busy'));
    receivingId = h.id;
    notify();
    try {
      final done = await repository.receive(h.id);
      justReceived = done;
      analytics.track(Events.handoffReceived, {'minutes_after': '${done.minutesWaiting}'});
      return Received(done);
    } on AppFailure catch (e) {
      final outcome = receiveOutcomeOf(e);
      if (outcome is ReceiveFailed) fail(e);
      return outcome;
    } finally {
      receivingId = null;
      notify();
      await refresh();
    }
  }
}
