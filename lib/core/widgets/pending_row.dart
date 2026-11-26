import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// The 26 checkbox of a pending item (DESIGN.md §5): radius 8, 2 px `#AEB6C6`; done = filled
/// `primaryText` with a white check. While [busy], a small spinner instead.
class PendingBox extends StatelessWidget {
  const PendingBox({super.key, required this.done, this.size = 26, this.busy = false});

  final bool done;
  final double size;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: done ? AppColors.primaryText : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: done ? null : Border.all(color: AppColors.checkbox, width: 2),
      ),
      child: busy
          ? const Padding(
              padding: EdgeInsets.all(5),
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
            )
          : done
          ? Icon(Icons.check_rounded, size: size * 0.7, color: AppColors.surface)
          : null,
    );
  }
}

/// A pending item on the handoff detail: checkbox + text; done = struck through `muted` + who closed it.
class PendingRow extends StatelessWidget {
  const PendingRow({super.key, required this.text, required this.done, this.closedBy, this.onTap, this.busy = false});

  final String text;
  final bool done;
  final String? closedBy;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      button: onTap != null,
      child: InkWell(
        onTap: done || busy ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              PendingBox(done: done, busy: busy),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  text,
                  style: done
                      ? AppText.note.copyWith(
                          color: AppColors.muted,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.muted,
                        )
                      : AppText.note,
                ),
              ),
              if (done && closedBy != null) ...[
                const SizedBox(width: 8),
                Text(closedBy!, style: AppText.small.copyWith(fontSize: 14)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
