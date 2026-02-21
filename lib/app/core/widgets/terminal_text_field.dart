import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Terminal-style text field component
class TerminalTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final int? maxLines;
  final bool readOnly;
  final ValueChanged<String>? onChanged;
  final TextStyle? style;
  final bool expands;
  final TextAlignVertical? textAlignVertical;

  const TerminalTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.errorText,
    this.maxLines = 1,
    this.readOnly = false,
    this.onChanged,
    this.style,
    this.expands = false,
    this.textAlignVertical,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      expands: expands,
      textAlignVertical: textAlignVertical,
      readOnly: readOnly,
      onChanged: onChanged,
      style:
          style ??
          const TextStyle(
            fontSize: 13,
            color: AppColors.textPrimary,
            fontFamily: 'JetBrains Mono',
          ),
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        errorText: errorText,
        filled: true,
        fillColor: AppColors.inputBg,
        contentPadding: const EdgeInsets.all(12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
    );
  }
}
