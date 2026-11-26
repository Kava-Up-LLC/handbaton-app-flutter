import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/loadable.dart';
import '../items/data/items_repository.dart';
import 'data/handoff.dart';
import 'data/handoffs_repository.dart';
import 'receive_outcome.dart';

/// What happened when someone ticked a pending item.
enum CloseOutcome { closed, alreadyClosed, failed }

/// Handoff detail: the baton, the incident box, the note, the pending items (tap to close) and Received.
class DetailController extends LoadableController {
  DetailController({required this.handoffId, required this.handoffs, required this.items, required this.analytics});

  final String handoffId;
  final HandoffsRepository handoffs;
  final ItemsRepository items;
  final Analytics analytics;

  Handoff? handoff;
  bool receiving = false;
  String? closingId;

  @override
  Future<void> fetch() async {
    handoff = await handoffs.get(handoffId);
  }

  Future<ReceiveOutcome> receive() async {
    final h = handoff;
    if (h == null || receiving) return ReceiveFailed(const AppFailure(FailureKind.unexpected, 'busy'));
    receiving = true;
    notify();
    try {
      final done = await handoffs.receive(h.id);
      analytics.track(Events.handoffReceived, {'minutes_after': '${done.minutesWaiting}'});
      return Received(done);
    } on AppFailure catch (e) {
      final outcome = receiveOutcomeOf(e);
      if (outcome is ReceiveFailed) fail(e);
      return outcome;
    } finally {
      receiving = false;
      await refresh();
    }
  }

  Future<CloseOutcome> close(PendingItem item) async {
    if (closingId != null || item.closed) return CloseOutcome.failed;
    closingId = item.id;
    notify();
    try {
      await items.close(item.id);
      analytics.track(Events.itemClosed);
      return CloseOutcome.closed;
    } on AppFailure catch (e) {
      if (e.kind == FailureKind.alreadyClosed) return CloseOutcome.alreadyClosed;
      fail(e);
      return CloseOutcome.failed;
    } finally {
      closingId = null;
      await refresh();
    }
  }
}
