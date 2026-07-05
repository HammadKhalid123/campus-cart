import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../utils/app_colors.dart';
import '../utils/ui_metrics.dart';

class WriteThroughAiButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;

  const WriteThroughAiButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          : const Icon(
              Icons.auto_awesome,
              size: 18,
              color: AppColors.primary,
            ),
      label: Text(
        isLoading ? 'Generating...' : AppStrings.writeThroughAi,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        backgroundColor: AppColors.infoBox,
        shape: const RoundedRectangleBorder(
          borderRadius: UiMetrics.smallBorderRadius,
        ),
      ),
    );
  }
}