import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/ui_metrics.dart';

class LabeledTextField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController? controller;
  final bool enabled; // ✅ added
  final TextInputType? keyboardType;

  const LabeledTextField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.enabled = true, // ✅ default value
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: UiMetrics.labelSpacing),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          decoration: UiMetrics.inputDecoration(
            hintText: hintText,
            enabled: enabled,
          ),
        ),
      ],
    );
  }
}