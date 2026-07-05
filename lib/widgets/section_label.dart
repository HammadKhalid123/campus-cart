import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class SectionLabel extends StatelessWidget {
  final String text;
  final double fontSize;
  final FontWeight fontWeight;

  const SectionLabel({
    super.key,
    required this.text,
    this.fontSize = 14,
    this.fontWeight = FontWeight.w600,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.textPrimary,
            fontSize: fontSize,
            fontWeight: fontWeight,
            height: 1.2,
          ),
    );
  }
}
