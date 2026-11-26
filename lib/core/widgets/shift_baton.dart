import 'package:flutter/material.dart';

import '../shift.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// "● Night → ● Morning" (DESIGN.md §5): the two shift dots and an arrow, so you see which change it is
/// without reading. [size] is the text size: 15 in lists, 18 on the For you card, 20 on detail.
class ShiftBaton extends StatelessWidget {
  const ShiftBaton({super.key, required this.from, required this.to, this.size = 15});

  final Shift from;
  final Shift to;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dot = size >= 18 ? 22.0 : 16.0;
    return Semantics(
      label: '${from.label} to ${to.label}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShiftDot(shift: from, size: dot),
          SizedBox(width: size * 0.45),
          Text(from.label, style: AppText.baton(size)),
          SizedBox(width: size * 0.55),
          Icon(Icons.arrow_forward_rounded, size: size + 2, color: AppColors.muted),
          SizedBox(width: size * 0.55),
          ShiftDot(shift: to, size: dot),
          SizedBox(width: size * 0.45),
          Text(to.label, style: AppText.baton(size)),
        ],
      ),
    );
  }
}

class ShiftDot extends StatelessWidget {
  const ShiftDot({super.key, required this.shift, this.size = 16});

  final Shift shift;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: shift.color, shape: BoxShape.circle),
    );
  }
}
