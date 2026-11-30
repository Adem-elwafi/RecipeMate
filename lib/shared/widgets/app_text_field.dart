import 'package:flutter/material.dart';
import 'package:recipemate/core/theme/app_colors.dart';
import 'package:recipemate/core/theme/app_text_styles.dart';

/// Styled text field matching RecipeMate inputs.
/// Aligned with `docs/design/RecipeMate.html`:
/// - Height: 50-52px, Radius: 14px
/// - Border: 1.5px solid primary / subtle outline
/// - Colors come from Theme.of(context) so dark mode works everywhere.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.validator,
    this.maxLines = 1,
    this.autofocus = false,
    this.isSearch = false,
  });

  /// Variante barre de recherche (rayon 16, bordure 1px).
  final bool isSearch;

  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final int maxLines;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = isSearch ? 16.0 : 14.0;
    // Barre de recherche : bordure 1px #E4DFD2 ; champ standard : 1.5px.
    final idleColor = isDark
        ? colors.outlineVariant
        : (isSearch ? AppColors.chipBorder : AppColors.outlineMuted);
    final idleWidth = isSearch ? 1.0 : 1.5;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color, width: width),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: AppTextStyles.captionMedium.copyWith(
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          validator: validator,
          maxLines: maxLines,
          autofocus: autofocus,
          style: AppTextStyles.body.copyWith(color: colors.onSurface),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTextStyles.caption.copyWith(
              color: colors.onSurfaceVariant,
            ),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: colors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            errorStyle: AppTextStyles.badge.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w500,
            ),
            border: border(idleColor, idleWidth),
            enabledBorder: border(idleColor, idleWidth),
            focusedBorder: border(colors.primary, 1.5),
            errorBorder: border(colors.error, 1.5),
            focusedErrorBorder: border(colors.error, 1.5),
          ),
        ),
      ],
    );
  }
}
