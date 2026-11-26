import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import 'buttons.dart';

/// The top of a pushed screen: round back button and a centered title (New business, Join a business,
/// New handoff, Handoff).
class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: RoundIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: 'Back',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
            ),
            Text(title, style: AppText.navTitle),
          ],
        ),
      ),
    );
  }
}
