import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/time_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/shift_baton.dart';
import '../data/handoff.dart';

/// "From Ana · 6:52 am" (+ " · nobody confirmed in 37 min" when not received).
String fromLine(Handoff h, {bool withDay = false}) {
  final when = withDay ? TimeFormat.withDay(h.createdAt) : TimeFormat.short(h.createdAt);
  final late = h.notReceived ? ' · nobody confirmed in ${TimeFormat.minutes(h.minutesWaiting)}' : '';
  return 'From ${h.author} · $when$late';
}

/// "Received by Luis · 7:04 am".
String receivedLine(Handoff h) =>
    'Received by ${h.receiver}${h.receivedAt == null ? '' : ' · ${TimeFormat.short(h.receivedAt!)}'}';

/// A handoff in the list (DESIGN.md §5): baton + status chip; "From Ana · 6:52 am"; the note (2 lines);
/// Incident / "2 pending"; "Received by…" on its own line. Ring: `primary` for my waiting handoff,
/// `alert` when not received.
class HandoffCard extends StatelessWidget {
  const HandoffCard({super.key, required this.handoff, required this.onTap, this.showNote = true});

  final Handoff handoff;
  final VoidCallback onTap;
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    final h = handoff;
    final ring = h.notReceived
        ? AppColors.alert
        : (h.byMe && h.status == HandoffStatus.waiting)
        ? AppColors.primary
        : null;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: ring == null ? BorderSide.none : BorderSide(color: ring, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('handoff_${h.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ShiftBaton(from: h.from, to: h.to),
                    ),
                  ),
                  if (h.notReceived)
                    const InfoChip.notReceived()
                  else if (h.status == HandoffStatus.waiting)
                    const InfoChip.waiting(),
                ],
              ),
              const SizedBox(height: 4),
              Text(fromLine(h), style: AppText.small.copyWith(fontSize: 14)),
              if (showNote && h.note.isNotEmpty && !h.received && !h.notReceived) ...[
                const SizedBox(height: 8),
                Text(h.note, style: AppText.note, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              if (h.incident || h.itemsOpen > 0) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (h.incident) const InfoChip.incident(),
                    if (h.itemsOpen > 0) InfoChip.pending(h.itemsOpen),
                  ],
                ),
              ],
              if (h.received) ...[const SizedBox(height: 10), InfoChip.received(receivedLine(h))],
            ],
          ),
        ),
      ),
    );
  }
}

/// The For you card (DESIGN.md §5, design/screens/08): 2 px `morning` ring, "Your shift starts · Morning",
/// baton 18, from line, the whole note, chips and the big **Received** — which turns into the Received
/// line once confirmed (design/screens/10).
class ForYouCard extends StatelessWidget {
  const ForYouCard({
    super.key,
    required this.handoff,
    required this.onReceive,
    required this.onTap,
    this.receiving = false,
  });

  final Handoff handoff;
  final VoidCallback onReceive;
  final VoidCallback onTap;
  final bool receiving;

  @override
  Widget build(BuildContext context) {
    final h = handoff;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: h.received ? BorderSide.none : const BorderSide(color: AppColors.morning, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        key: const Key('for_you_card'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!h.received) ...[
                Text(
                  'Your shift starts · ${h.to.label}',
                  style: AppText.small.copyWith(color: AppColors.waiting, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
              ],
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: ShiftBaton(from: h.from, to: h.to, size: 18),
              ),
              const SizedBox(height: 4),
              Text(fromLine(h), style: AppText.small.copyWith(fontSize: 14)),
              const SizedBox(height: 10),
              Text(h.note, style: AppText.note.copyWith(fontSize: 16.5)),
              if (h.incident || h.itemsOpen > 0) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (h.incident) const InfoChip.incident(),
                    if (h.itemsOpen > 0) InfoChip.pending(h.itemsOpen),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: h.received
                    ? ReceivedLine(key: const ValueKey('received'), text: receivedLine(h))
                    : PrimaryButton(
                        key: const Key('receive_button'),
                        label: 'Received',
                        icon: Icons.check_rounded,
                        busy: receiving,
                        onPressed: onReceive,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// After confirming: 52 high, radius 16, `primaryTint`, check + "Received by Luis · 7:04 am".
class ReceivedLine extends StatelessWidget {
  const ReceivedLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_rounded, color: AppColors.primaryText, size: 22),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              style: AppText.body.copyWith(color: AppColors.primaryText, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
