import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// A 28-high round chip with an icon (DESIGN.md §5 "Status chips"): Waiting, Received by…, Not received,
/// Incident, "2 pending", "2nd shift".
class InfoChip extends StatelessWidget {
  const InfoChip({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.height = 28,
  });

  /// Waiting (`waitingTint`, clock).
  const InfoChip.waiting({super.key})
    : label = 'Waiting',
      background = AppColors.waitingTint,
      foreground = AppColors.waiting,
      icon = Icons.schedule_rounded,
      height = 28;

  /// Not received (`alertTint`, warning).
  const InfoChip.notReceived({super.key})
    : label = 'Not received',
      background = AppColors.alertTint,
      foreground = AppColors.alert,
      icon = Icons.warning_amber_rounded,
      height = 28;

  /// Incident (same red).
  const InfoChip.incident({super.key})
    : label = 'Incident',
      background = AppColors.alertTint,
      foreground = AppColors.alert,
      icon = Icons.warning_amber_rounded,
      height = 28;

  /// "2 pending" (light grey with the list icon).
  const InfoChip.pending(int n, {super.key})
    : label = '$n pending',
      background = AppColors.bg,
      foreground = AppColors.muted,
      icon = Icons.format_list_bulleted_rounded,
      height = 28;

  /// "Received by Ana · 10:09 pm" (`primaryTint`, check).
  const InfoChip.received(String text, {super.key})
    : label = text,
      background = AppColors.primaryTint,
      foreground = AppColors.primaryText,
      icon = Icons.check_rounded,
      height = 28;

  /// "2nd shift" (`waitingTint`, no icon).
  const InfoChip.carried(String text, {super.key})
    : label = text,
      background = AppColors.waitingTint,
      foreground = AppColors.waiting,
      icon = null,
      height = 28;

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: ShapeDecoration(color: background, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15, color: foreground), const SizedBox(width: 5)],
          Flexible(
            child: Text(
              label,
              style: AppText.chip.copyWith(color: foreground),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The manager's filter chips: "All · 14" / "Not received · 1". Selected = `deep` fill, white text.
class FilterChipButton extends StatelessWidget {
  const FilterChipButton({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: selected ? AppColors.deep : AppColors.surface,
            shape: StadiumBorder(
              side: selected ? BorderSide.none : const BorderSide(color: AppColors.line, width: 1.5),
            ),
          ),
          child: Text(
            label,
            style: AppText.chip.copyWith(fontSize: 15, color: selected ? AppColors.surface : AppColors.ink),
          ),
        ),
      ),
    );
  }
}
