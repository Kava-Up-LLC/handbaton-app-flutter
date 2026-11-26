import '../../core/errors.dart';
import 'data/handoff.dart';

/// What happened when someone tapped Received (spec §2 rule 6).
sealed class ReceiveOutcome {
  const ReceiveOutcome();
}

/// Saved with my name and the time.
class Received extends ReceiveOutcome {
  const Received(this.handoff);
  final Handoff handoff;
}

/// Someone else confirmed it first: "Already received by Paula". Nothing changes.
class AlreadyReceived extends ReceiveOutcome {
  const AlreadyReceived(this.byName);
  final String byName;
}

/// The author can't confirm their own handoff.
class OwnHandoff extends ReceiveOutcome {
  const OwnHandoff();
}

/// It didn't reach the cloud (the banner shows why).
class ReceiveFailed extends ReceiveOutcome {
  const ReceiveFailed(this.failure);
  final AppFailure failure;
}

/// Maps a `receive` failure to its outcome.
ReceiveOutcome receiveOutcomeOf(AppFailure e) => switch (e.kind) {
  FailureKind.alreadyReceived => AlreadyReceived(e.data['received_by_name'] as String? ?? 'someone else'),
  FailureKind.ownHandoff => const OwnHandoff(),
  _ => ReceiveFailed(e),
};
