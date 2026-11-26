import 'package:flutter/material.dart';

import '../role.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// "Your role": two tiles side by side. Selected = 2 px `primary` border + `primaryTint` (DESIGN.md §5).
class RoleTiles extends StatelessWidget {
  const RoleTiles({super.key, required this.value, required this.onChanged});

  final Role value;
  final ValueChanged<Role> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your role', style: AppText.label.copyWith(color: AppColors.ink, fontSize: 15)),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final r in Role.values) ...[
                Expanded(
                  child: _Tile(role: r, selected: r == value, onTap: () => onChanged(r)),
                ),
                if (r != Role.values.last) const SizedBox(width: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.role, required this.selected, required this.onTap});

  final Role role;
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
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryTint : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? AppColors.primary : AppColors.line, width: selected ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(role.label, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(role.description, style: AppText.small.copyWith(fontSize: 13.5)),
            ],
          ),
        ),
      ),
    );
  }
}
