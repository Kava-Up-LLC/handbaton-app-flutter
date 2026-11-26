import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../business_code.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Six 46×58 boxes, radius 14, 3 + gap + 3 (DESIGN.md §5). One hidden text field behind them, so typing
/// auto-advances and pasting "k4m 7tr" fills all six.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({super.key, required this.controller, required this.focusNode, required this.onChanged});

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: focusNode.requestFocus,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The real input: invisible, but focusable and pasteable.
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 58,
              child: TextField(
                key: const Key('code_input'),
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                showCursor: false,
                textCapitalization: TextCapitalization.characters,
                keyboardType: TextInputType.visiblePassword,
                inputFormatters: [_CodeFormatter()],
                onChanged: onChanged,
                decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
              ),
            ),
          ),
          IgnorePointer(
            child: ListenableBuilder(
              listenable: Listenable.merge([controller, focusNode]),
              builder: (context, _) {
                final text = controller.text;
                final focused = focusNode.hasFocus;
                Widget box(int i) {
                  final active =
                      focused &&
                      (i == text.length || (i == BusinessCode.length - 1 && text.length == BusinessCode.length));
                  return Container(
                    width: 46,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: active ? AppColors.ink : Colors.transparent, width: 2),
                      boxShadow: AppColors.shadow,
                    ),
                    child: Text(i < text.length ? text[i] : '', style: AppText.title.copyWith(fontSize: 24)),
                  );
                }

                return FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++) ...[box(i), if (i < 2) const SizedBox(width: 10)],
                      const SizedBox(width: 24),
                      for (var i = 3; i < 6; i++) ...[box(i), if (i < 5) const SizedBox(width: 10)],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final clean = BusinessCode.normalize(newValue.text);
    return TextEditingValue(
      text: clean,
      selection: TextSelection.collapsed(offset: clean.length),
    );
  }
}
