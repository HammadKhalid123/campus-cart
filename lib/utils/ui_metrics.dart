import 'package:flutter/material.dart';

import 'app_colors.dart';

class UiMetrics {
  static const double pageHorizontalPadding = 16;
  static const double pageVerticalPadding = 16;
  static const double sectionSpacing = 20;
  static const double labelSpacing = 8;
  static const double itemSpacing = 12;
  static const double smallSpacing = 6;
  static const double tinySpacing = 4;

  static const double smallRadius = 12;
  static const double mediumRadius = 16;
  static const double largeRadius = 20;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: pageHorizontalPadding,
    vertical: pageVerticalPadding,
  );

  static const EdgeInsets pageHorizontalPaddingOnly = EdgeInsets.symmetric(
    horizontal: pageHorizontalPadding,
  );

  static const EdgeInsets pageVerticalPaddingOnly = EdgeInsets.symmetric(
    vertical: pageVerticalPadding,
  );

  static const EdgeInsets fieldContentPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 14,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(14);

  static const BorderRadius smallBorderRadius = BorderRadius.all(
    Radius.circular(smallRadius),
  );

  static const BorderRadius mediumBorderRadius = BorderRadius.all(
    Radius.circular(mediumRadius),
  );

  static InputDecoration inputDecoration({
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool enabled = true,
    EdgeInsetsGeometry? contentPadding,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: enabled ? AppColors.surface : AppColors.infoBox,
      contentPadding: contentPadding ?? fieldContentPadding,
      border: const OutlineInputBorder(
        borderRadius: smallBorderRadius,
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: smallBorderRadius,
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: smallBorderRadius,
        borderSide: BorderSide(color: AppColors.primary, width: 1.4),
      ),
      disabledBorder: const OutlineInputBorder(
        borderRadius: smallBorderRadius,
        borderSide: BorderSide(color: AppColors.inputBorder),
      ),
    );
  }

  static BoxDecoration cardDecoration({
    Color color = AppColors.surface,
    BorderRadius? borderRadius,
    Color borderColor = AppColors.inputBorder,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: borderRadius ?? smallBorderRadius,
      border: Border.all(color: borderColor),
    );
  }
}