import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// The `deep` snackbar (DESIGN.md §5): radius 18, 56 high, above the tab bar, 4 seconds, white text
/// with a bold first part — "**Sent to 4 people.** Waiting for Morning."
void showDarkSnackbar(
  BuildContext context, {
  required String bold,
  String? rest,
  IconData icon = Icons.check_rounded,
  bool aboveTabBar = true,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final bottom = (aboveTabBar ? 22 + 68 + 12.0 : 16.0) + MediaQuery.paddingOf(context).bottom;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.deep,
      elevation: 0,
      margin: EdgeInsets.fromLTRB(20, 0, 20, bottom),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      content: SizedBox(
        height: 56,
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.surface),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: bold,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (rest != null) TextSpan(text: ' $rest'),
                  ],
                ),
                style: AppText.bodyMuted.copyWith(color: AppColors.surface, fontSize: 16, height: 1.25),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
