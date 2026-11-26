import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// The two tabs. The `+` in the middle is not a tab: it opens Write a handoff.
enum AppTab { handoffs, items }

const writeHandoffButtonKey = Key('tab_write_handoff');

/// The floating white pill (DESIGN.md §5): left/right 40, bottom 22 + safe area, height 68, radius 34.
/// Active = `deep` pill 48 high with icon + label; inactive = 46 circle; middle = 52 `primary` `+`.
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({super.key, required this.current, required this.onSelect, required this.onWrite});

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final VoidCallback onWrite;

  /// How much a scrolling list must leave free at the bottom (DESIGN.md §4).
  static const bottomSpace = 110.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 40, right: 40, bottom: 22 + MediaQuery.paddingOf(context).bottom),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(34),
          boxShadow: AppColors.shadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Slot(
              tab: AppTab.handoffs,
              icon: Icons.history_rounded,
              label: 'Handoffs',
              current: current,
              onSelect: onSelect,
            ),
            _PlusButton(onPressed: onWrite),
            _Slot(
              tab: AppTab.items,
              icon: Icons.checklist_rounded,
              label: 'Open items',
              current: current,
              onSelect: onSelect,
            ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.tab,
    required this.icon,
    required this.label,
    required this.current,
    required this.onSelect,
  });

  final AppTab tab;
  final IconData icon;
  final String label;
  final AppTab current;
  final ValueChanged<AppTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final active = tab == current;
    return Semantics(
      label: label,
      selected: active,
      button: true,
      child: GestureDetector(
        key: Key('tab_${tab.name}'),
        onTap: () => onSelect(tab),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: active ? 48 : 46,
          width: active ? null : 46,
          padding: active ? const EdgeInsets.symmetric(horizontal: 18) : EdgeInsets.zero,
          decoration: active
              ? const ShapeDecoration(color: AppColors.deep, shape: StadiumBorder())
              : BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.line, width: 1.5),
                ),
          child: active
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 22, color: AppColors.surface),
                    const SizedBox(width: 8),
                    Text(label, style: AppText.body.copyWith(color: AppColors.surface)),
                  ],
                )
              : Icon(icon, size: 22, color: AppColors.muted),
        ),
      ),
    );
  }
}

class _PlusButton extends StatelessWidget {
  const _PlusButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Write a handoff',
      button: true,
      child: Material(
        key: writeHandoffButtonKey,
        color: AppColors.primary,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.add_rounded, size: 30, color: AppColors.surface),
          ),
        ),
      ),
    );
  }
}
