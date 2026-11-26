import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// A label above a white input, radius 18. Focused = 2 px `ink` border (design/screens/02, 04, 06).
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.maxLength,
    this.onChanged,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.minLines = 1,
    this.maxLines = 1,
    this.fieldKey,
    this.capitalization = TextCapitalization.words,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final IconData? icon;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final int minLines;
  final int maxLines;
  final Key? fieldKey;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label.copyWith(color: AppColors.ink, fontSize: 15)),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: AppColors.shadow),
          child: TextField(
            key: fieldKey,
            controller: controller,
            autofocus: autofocus,
            maxLength: maxLength,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: textInputAction,
            textCapitalization: capitalization,
            minLines: minLines,
            maxLines: maxLines,
            style: maxLines > 1 ? AppText.note : AppText.note.copyWith(fontSize: 17),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              counterText: '',
              hintText: hint,
              hintStyle: AppText.bodyMuted.copyWith(fontSize: maxLines > 1 ? 16 : 17),
              prefixIcon: icon == null ? null : Icon(icon, color: AppColors.muted, size: 22),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.ink, width: 2)),
            ),
          ),
        ),
      ],
    );
  }
}
