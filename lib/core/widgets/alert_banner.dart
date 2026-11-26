import 'package:flutter/material.dart';

import '../errors.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'buttons.dart';

/// "No connection · Handoffs need internet to send and confirm." with **Retry** (DESIGN.md §5,
/// design/screens/14). The same banner on every screen; other failures use the same card with their words.
class AlertBanner extends StatelessWidget {
  const AlertBanner({super.key, required this.failure, this.onRetry});

  final AppFailure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.shadow,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColors.alertTint, shape: BoxShape.circle),
            child: Icon(
              failure.isNoConnection ? Icons.wifi_off_rounded : Icons.warning_amber_rounded,
              size: 20,
              color: AppColors.alert,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(failure.title, style: AppText.body),
                const SizedBox(height: 2),
                Text(failure.message, style: AppText.small.copyWith(fontSize: 14, height: 1.2)),
              ],
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            PillButton(label: 'Retry', onPressed: onRetry, height: 42, fontSize: 16),
          ],
        ],
      ),
    );
  }
}

/// Grey blocks under the banner and while the first load runs.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.height = 90, this.radius = 20});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(color: AppColors.skeleton, borderRadius: BorderRadius.circular(radius)),
    );
  }
}

/// The skeleton of design/screens/14: one big card and two smaller ones.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [Skeleton(height: 200, radius: 22), SizedBox(height: 10), Skeleton(), SizedBox(height: 10), Skeleton()],
    );
  }
}
