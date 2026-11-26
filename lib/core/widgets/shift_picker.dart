import 'package:flutter/material.dart';

import '../shift.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'shift_baton.dart';

/// "From" / "To": three 44-high pills with dot + name; selected = 2 px `ink` border (DESIGN.md §5).
class ShiftPicker extends StatelessWidget {
  const ShiftPicker({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final Shift value;
  final ValueChanged<Shift> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final s in Shift.values) ...[
              Expanded(
                child: Semantics(
                  button: true,
                  selected: s == value,
                  label: '$label ${s.label}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: Key('${label.toLowerCase()}_${s.key}'),
                    onTap: () => onChanged(s),
                    child: Container(
                      height: 44,
                      decoration: ShapeDecoration(
                        color: AppColors.surface,
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: s == value ? AppColors.ink : AppColors.line,
                            width: s == value ? 2 : 1,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ShiftDot(shift: s, size: 12),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              s.label,
                              style: AppText.body.copyWith(fontSize: 15),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (s != Shift.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}
