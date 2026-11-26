import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_services.dart';
import '../../../core/poller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/dark_snackbar.dart';
import '../../../core/widgets/nav_bar.dart';
import '../../../core/widgets/pending_row.dart';
import '../../../core/widgets/shift_baton.dart';
import '../data/handoff.dart';
import '../detail_controller.dart';
import '../receive_outcome.dart';
import 'handoff_card.dart';

/// Handoff (design/screens/09): baton, author and time, the incident box, the note, the pending items
/// (tap to close) and **Received** at the bottom — hidden for the author and once received, then the
/// "Received by Luis · 7:04 am" line.
class HandoffDetailView extends StatefulWidget {
  const HandoffDetailView({super.key, required this.services, required this.handoffId});

  final AppServices services;
  final String handoffId;

  @override
  State<HandoffDetailView> createState() => _HandoffDetailViewState();
}

class _HandoffDetailViewState extends State<HandoffDetailView> {
  late final DetailController _c = DetailController(
    handoffId: widget.handoffId,
    handoffs: widget.services.handoffs,
    items: widget.services.items,
    analytics: widget.services.analytics,
  );
  late final Poller _poller = Poller(
    onTick: _c.refresh,
    isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
  );

  @override
  void initState() {
    super.initState();
    _c.load();
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    _c.dispose();
    super.dispose();
  }

  Future<void> _receive() async {
    final outcome = await _c.receive();
    if (!mounted) return;
    switch (outcome) {
      case Received(:final handoff):
        HapticFeedback.lightImpact();
        showDarkSnackbar(context, bold: 'Received.', rest: '${handoff.authorName} can see it.', aboveTabBar: false);
      case AlreadyReceived(:final byName):
        showDarkSnackbar(
          context,
          bold: 'Already received by $byName.',
          icon: Icons.info_outline_rounded,
          aboveTabBar: false,
        );
      case OwnHandoff():
        showDarkSnackbar(context, bold: 'This is your handoff.', aboveTabBar: false);
      case ReceiveFailed():
        break;
    }
  }

  Future<void> _close(PendingItem item) async {
    final outcome = await _c.close(item);
    if (!mounted) return;
    if (outcome == CloseOutcome.alreadyClosed) {
      showDarkSnackbar(context, bold: 'Already closed.', icon: Icons.info_outline_rounded, aboveTabBar: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final h = _c.handoff;
            return Column(
              children: [
                const NavBar(title: 'Handoff'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      if (_c.failure != null) ...[
                        AlertBanner(failure: _c.failure!, onRetry: _c.load),
                        const SizedBox(height: 14),
                      ],
                      if (h == null)
                        if (_c.failure == null || _c.failure!.isNoConnection) const SkeletonList() else const SizedBox()
                      else
                        ..._content(h),
                    ],
                  ),
                ),
                if (h != null && !h.byMe)
                  BottomAction(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: h.received
                          ? ReceivedLine(key: const ValueKey('received'), text: receivedLine(h))
                          : PrimaryButton(
                              key: const Key('detail_receive'),
                              label: 'Received',
                              icon: Icons.check_rounded,
                              busy: _c.receiving,
                              onPressed: _receive,
                            ),
                    ),
                  )
                else if (h != null && h.received)
                  BottomAction(child: ReceivedLine(text: receivedLine(h))),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _content(Handoff h) {
    final open = h.items.where((i) => !i.closed).length;
    return [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ShiftBaton(from: h.from, to: h.to, size: 20),
      ),
      const SizedBox(height: 6),
      Text(fromLine(h, withDay: true), style: AppText.small.copyWith(fontSize: 14)),
      const SizedBox(height: 16),
      if (h.incident) ...[
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(color: AppColors.alertTint, borderRadius: BorderRadius.circular(18)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.alert, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Incident: ${_firstSentence(h.note)}',
                  style: AppText.body.copyWith(color: AppColors.alertText, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.shadow,
        ),
        child: Text(h.note, style: AppText.note),
      ),
      if (h.items.isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pending · $open open', style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              for (var i = 0; i < h.items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.line),
                PendingRow(
                  key: Key('pending_${h.items[i].id}'),
                  text: h.items[i].text,
                  done: h.items[i].closed,
                  closedBy: h.items[i].closedByName,
                  busy: _c.closingId == h.items[i].id,
                  onTap: () => _close(h.items[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    ];
  }
}

/// The incident box headline: the note's first sentence or line.
String _firstSentence(String note) {
  final t = note.trim();
  final end = RegExp(r'(?<=[.!?])\s|\n').firstMatch(t);
  final s = end == null ? t : t.substring(0, end.start).trim();
  return s.length > 120 ? '${s.substring(0, 117)}…' : s;
}
