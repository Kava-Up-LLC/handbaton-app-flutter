import 'package:flutter/material.dart';

import '../business_code.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// The top of Handoffs (DESIGN.md §5): business name (22/800), the code chip (tap = copy) and the role;
/// on the right the overlapping member avatars. Long-pressing the name is the hidden test crash (spec §10).
class BusinessHeader extends StatelessWidget {
  const BusinessHeader({
    super.key,
    required this.name,
    required this.code,
    required this.role,
    required this.members,
    required this.onCopyCode,
    required this.onLongPressName,
  });

  final String name;
  final String code;
  final String role;
  final List<String> members;
  final VoidCallback onCopyCode;
  final VoidCallback onLongPressName;

  @override
  Widget build(BuildContext context) {
    final shown = members.take(3).toList();
    final more = members.length - shown.length;
    final count = shown.length + (more > 0 ? 1 : 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  key: const Key('business_name'),
                  onLongPress: onLongPressName,
                  child: Text(name, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (code.isNotEmpty) CodeChip(code: code, onTap: onCopyCode),
                    if (role.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(role, style: AppText.small.copyWith(fontSize: 14)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (count > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                width: 30.0 + (count - 1) * 26,
                height: 30,
                child: Stack(
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      Positioned(
                        left: i * 26.0,
                        child: Avatar(name: shown[i], index: i),
                      ),
                    if (more > 0)
                      Positioned(
                        left: shown.length * 26.0,
                        child: Avatar(name: '+$more', index: -1, raw: true),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A round 30 avatar with the member's initial and a white ring.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, required this.index, this.size = 30, this.raw = false});

  final String name;
  final int index;
  final double size;
  final bool raw;

  @override
  Widget build(BuildContext context) {
    final text = raw ? name : (name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase());
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: index < 0 ? AppColors.line : AppColors.avatars[index % AppColors.avatars.length],
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.bg, width: 2),
      ),
      child: Text(text, style: AppText.chip.copyWith(fontSize: size * 0.4)),
    );
  }
}

/// "K4M 7TR ⧉" in a white pill with a `line` border (tap = copy).
class CodeChip extends StatelessWidget {
  const CodeChip({super.key, required this.code, required this.onTap});

  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy code ${BusinessCode.format(code)}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: const ShapeDecoration(
            color: AppColors.surface,
            shape: StadiumBorder(side: BorderSide(color: AppColors.line, width: 1.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(BusinessCode.format(code), style: AppText.chip.copyWith(fontSize: 14, letterSpacing: 1.2)),
              const SizedBox(width: 6),
              const Icon(Icons.content_copy_rounded, size: 13, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
