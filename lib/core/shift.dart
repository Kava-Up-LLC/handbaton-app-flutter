import 'package:flutter/painting.dart';

import 'theme/app_colors.dart';

/// The three fixed shifts (spec §2 rule 4), with their label and color (DESIGN.md §2).
enum Shift {
  morning('Morning', AppColors.morning),
  afternoon('Afternoon', AppColors.afternoon),
  night('Night', AppColors.night);

  const Shift(this.label, this.color);

  final String label;
  final Color color;

  /// The name the cloud uses ('morning', …).
  String get key => name;

  static Shift? tryParse(String? v) {
    for (final s in values) {
      if (s.name == v) return s;
    }
    return null;
  }

  static Shift parse(String? v) => tryParse(v) ?? Shift.morning;
}
