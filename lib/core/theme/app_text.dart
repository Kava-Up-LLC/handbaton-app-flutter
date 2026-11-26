import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The type scale of DESIGN.md §3. Figtree everywhere, tabular figures for times and codes.
abstract final class AppText {
  static const family = 'Figtree';
  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: family,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.12,
    color: AppColors.ink,
  );
  static const code = TextStyle(
    fontFamily: family,
    fontSize: 46,
    fontWeight: FontWeight.w800,
    letterSpacing: 6,
    height: 1.1,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
  static const title = TextStyle(
    fontFamily: family,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: AppColors.ink,
  );
  static const navTitle = TextStyle(
    fontFamily: family,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// The shift baton text: 15 in lists, 18 on the For you card, 20 on detail.
  static TextStyle baton(double size) =>
      TextStyle(fontFamily: family, fontSize: size, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.2);

  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.ink,
  );
  static const note = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.ink,
  );
  static const bodyMuted = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.muted,
  );
  static const small = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.muted,
    fontFeatures: _tabular,
  );
  static const chip = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
  static const label = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.muted);
  static const button = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.surface,
  );
}
