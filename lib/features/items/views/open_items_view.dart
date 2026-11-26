import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/poller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/time_format.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/dark_snackbar.dart';
import '../../../core/widgets/floating_tab_bar.dart';
import '../../../core/widgets/pending_row.dart';
import '../../handoffs/data/handoff.dart';
import '../../handoffs/detail_controller.dart';
import '../items_controller.dart';

/// Open items (design/screens/11): what carries over until someone closes it, with where it came from
/// and the "2nd shift" chip; tap the box to close. Closed today below, struck through.
class OpenItemsView extends StatefulWidget {
  const OpenItemsView({super.key, required this.services});

  final AppServices services;

  @override
  State<OpenItemsView> createState() => _OpenItemsViewState();
}

class _OpenItemsViewState extends State<OpenItemsView> {
  late final ItemsController _c = ItemsController(
    repository: widget.services.items,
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

  Future<void> _close(PendingItem item) async {
    final outcome = await _c.close(item);
    if (!mounted) return;
    if (outcome == CloseOutcome.alreadyClosed) {
      showDarkSnackbar(context, bold: 'Already closed.', icon: Icons.info_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.services.session;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          Widget pad(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: w);
          final children = <Widget>[
            const SizedBox(height: 12),
            pad(Text(session.name, style: AppText.small.copyWith(fontSize: 14))),
            pad(Text('Open items', style: AppText.title.copyWith(fontSize: 26))),
            const SizedBox(height: 6),
            pad(
              Text(
                'They carry over to the next shift until someone closes them.',
                style: AppText.bodyMuted.copyWith(fontSize: 15.5, height: 1.3),
              ),
            ),
            const SizedBox(height: 16),
          ];
          if (_c.failure != null && (!_c.loaded || _c.failure!.isNoConnection)) {
            children
              ..add(pad(AlertBanner(failure: _c.failure!, onRetry: _c.load)))
              ..add(const SizedBox(height: 14))
              ..add(pad(const SkeletonList()));
          } else if (_c.loading && !_c.loaded) {
            children.add(pad(const SkeletonList()));
          } else if (_c.isEmpty) {
            children.add(
              pad(
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Text(
                    'No open items. Pending items from a handoff show up here.',
                    style: AppText.bodyMuted.copyWith(fontSize: 17),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          } else {
            if (_c.failure != null) {
              children
                ..add(pad(AlertBanner(failure: _c.failure!, onRetry: _c.load)))
                ..add(const SizedBox(height: 12));
            }
            for (final i in _c.open) {
              children
                ..add(pad(_ItemRow(item: i, busy: _c.closingId == i.id, onTap: () => _close(i))))
                ..add(const SizedBox(height: 10));
            }
            for (final i in _c.closed) {
              children
                ..add(pad(_ItemRow(item: i)))
                ..add(const SizedBox(height: 10));
            }
          }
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
}

/// White card, radius 18: 28 checkbox · text 16/600 · "Night → Morning · Ana" · "2nd shift" chip.
/// Closed: checked, struck through, "Closed by Ana · 6:40 am", a little faded.
class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, this.onTap, this.busy = false});

  final PendingItem item;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final closed = item.closed;
    final sub = closed
        ? 'Closed by ${item.closedByName ?? 'someone'} · ${TimeFormat.short(item.closedAt!)}'
        : '${item.from.label} → ${item.to.label} · ${item.authorName}';
    final chip = closed ? null : item.carriedLabel;
    return Opacity(
      opacity: closed ? 0.75 : 1,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key('item_${item.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: closed || busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Row(
              children: [
                Semantics(
                  checked: closed,
                  label: closed ? 'Closed' : 'Close item',
                  child: PendingBox(done: closed, size: 28, busy: busy),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.text,
                        style: closed
                            ? AppText.body.copyWith(
                                color: AppColors.muted,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: AppColors.muted,
                              )
                            : AppText.body,
                      ),
                      const SizedBox(height: 2),
                      Text(sub, style: AppText.small.copyWith(fontSize: 13.5)),
                    ],
                  ),
                ),
                if (chip != null) ...[const SizedBox(width: 8), InfoChip.carried(chip)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
