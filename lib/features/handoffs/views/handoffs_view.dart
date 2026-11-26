import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_services.dart';
import '../../../core/business_code.dart';
import '../../../core/poller.dart';
import '../../../core/role.dart';
import '../../../core/shift.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/business_header.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/dark_snackbar.dart';
import '../../../core/widgets/floating_tab_bar.dart';
import '../../../core/widgets/shift_baton.dart';
import '../data/handoff.dart';
import '../handoffs_controller.dart';
import '../receive_outcome.dart';
import 'handoff_card.dart';
import 'handoff_detail_view.dart';

/// The Handoffs tab (design/screens/05, 07, 08, 10, 12, 14).
class HandoffsView extends StatefulWidget {
  const HandoffsView({super.key, required this.services, required this.onWrite});

  final AppServices services;
  final VoidCallback onWrite;

  @override
  State<HandoffsView> createState() => _HandoffsViewState();
}

class _HandoffsViewState extends State<HandoffsView> {
  late final HandoffsController _c = HandoffsController(
    repository: widget.services.handoffs,
    session: widget.services.session,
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

  Future<void> _open(Handoff h) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HandoffDetailView(services: widget.services, handoffId: h.id),
      ),
    );
    await _c.refresh();
  }

  Future<void> _receive(Handoff h) async {
    final outcome = await _c.receive(h);
    if (!mounted) return;
    switch (outcome) {
      case Received(:final handoff):
        HapticFeedback.lightImpact();
        final others = [
          handoff.authorName,
          ...widget.services.session.members
              .where((m) => m.role == Role.manager && m.name != widget.services.session.myName)
              .map((m) => m.name),
        ];
        showDarkSnackbar(context, bold: 'Received.', rest: '${_names(others)} can see it.');
      case AlreadyReceived(:final byName):
        showDarkSnackbar(context, bold: 'Already received by $byName.', icon: Icons.info_outline_rounded);
      case OwnHandoff():
        showDarkSnackbar(context, bold: 'This is your handoff.', rest: 'The next person confirms it.');
      case ReceiveFailed():
        break; // the banner says why
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.services.session;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([_c, session]),
        builder: (context, _) {
          final children = <Widget>[
            BusinessHeader(
              name: session.name,
              code: session.code,
              role: session.myRole.label,
              members: [for (final m in session.members) m.name],
              onCopyCode: () {
                Clipboard.setData(ClipboardData(text: BusinessCode.format(session.code)));
                showDarkSnackbar(context, bold: 'Code copied.', rest: 'Share it with your team.');
              },
              onLongPressName: widget.services.diagnostics.testCrash,
            ),
            const SizedBox(height: 16),
            ..._body(session.isManager),
          ];
          return RefreshIndicator(
            onRefresh: _c.refresh,
            child: ListView(
              padding: const EdgeInsets.only(bottom: FloatingTabBar.bottomSpace + 20),
              children: children,
            ),
          );
        },
      ),
    );
  }

  List<Widget> _body(bool manager) {
    Widget pad(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: w);
    if (_c.failure != null && (!_c.loaded || _c.failure!.isNoConnection)) {
      return [
        pad(AlertBanner(failure: _c.failure!, onRetry: _c.load)),
        const SizedBox(height: 14),
        pad(const SkeletonList()),
      ];
    }
    if (_c.loading && !_c.loaded) return [pad(const SkeletonList())];
    if (_c.isEmpty) return [pad(_Empty(onWrite: widget.onWrite))];

    final top = _c.topCard;
    return [
      if (_c.failure != null) ...[pad(AlertBanner(failure: _c.failure!, onRetry: _c.load)), const SizedBox(height: 12)],
      if (manager) ...[
        pad(
          Row(
            children: [
              FilterChipButton(
                key: const Key('filter_all'),
                label: 'All · ${_c.countAll}',
                selected: !_c.notReceivedOnly,
                onTap: () => _c.setNotReceivedOnly(false),
              ),
              const SizedBox(width: 8),
              FilterChipButton(
                key: const Key('filter_not_received'),
                label: 'Not received · ${_c.countNotReceived}',
                selected: _c.notReceivedOnly,
                onTap: () => _c.setNotReceivedOnly(true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
      if (top != null) ...[
        pad(
          ForYouCard(
            handoff: top,
            receiving: _c.receivingId == top.id,
            onReceive: () => _receive(top),
            onTap: () => _open(top),
          ),
        ),
        const SizedBox(height: 18),
      ],
      for (final h in _c.pinned) ...[pad(HandoffCard(handoff: h, onTap: () => _open(h))), const SizedBox(height: 10)],
      if (_c.today.isNotEmpty) ...[
        if (top != null || _c.pinned.isNotEmpty || !manager) pad(const _Section('Today')),
        for (final h in _c.today) ...[pad(HandoffCard(handoff: h, onTap: () => _open(h))), const SizedBox(height: 10)],
      ],
      if (_c.earlier.isNotEmpty) ...[
        pad(const _Section('Earlier')),
        for (final h in _c.earlier) ...[
          pad(HandoffCard(handoff: h, onTap: () => _open(h))),
          const SizedBox(height: 10),
        ],
      ],
      if (_c.notReceivedOnly && _c.pinned.isEmpty && _c.today.isEmpty && _c.earlier.isEmpty)
        pad(
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Text(
              'Every handoff was received.',
              style: AppText.bodyMuted.copyWith(fontSize: 17),
              textAlign: TextAlign.center,
            ),
          ),
        ),
    ];
  }
}

/// "Ana", "Ana and Marta", "Ana, Luis and Marta".
String _names(List<String> names) {
  final n = names.where((s) => s.isNotEmpty).toSet().toList();
  if (n.isEmpty) return 'Everyone';
  if (n.length == 1) return n.first;
  return '${n.sublist(0, n.length - 1).join(', ')} and ${n.last}';
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: AppText.body.copyWith(fontSize: 17)),
  );
}

/// "No handoffs yet" (design/screens/05).
class _Empty extends StatelessWidget {
  const _Empty({required this.onWrite});

  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const ShapeDecoration(
              color: AppColors.surface,
              shape: StadiumBorder(),
              shadows: AppColors.shadow,
            ),
            child: const FittedBox(
              child: ShiftBaton(from: Shift.night, to: Shift.morning, size: 18),
            ),
          ),
          const SizedBox(height: 22),
          Text('No handoffs yet', style: AppText.title.copyWith(fontSize: 24)),
          const SizedBox(height: 8),
          Text(
            'At the end of your shift, write what the next person needs to know. They confirm with one tap.',
            style: AppText.bodyMuted.copyWith(fontSize: 16.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          PillButton(
            label: 'Write a handoff',
            icon: Icons.add_rounded,
            background: AppColors.primary,
            height: 52,
            fontSize: 17,
            onPressed: onWrite,
          ),
        ],
      ),
    );
  }
}
