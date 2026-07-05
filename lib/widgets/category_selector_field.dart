import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../utils/app_colors.dart';
import '../utils/ui_metrics.dart';
import 'section_label.dart';

class CategorySelectorField extends StatelessWidget {
  final String label;
  final String hintText;
  final String? selectedCategory;
  final List<String> categories;
  final ValueChanged<String> onCategorySelected;
  final VoidCallback? onAddCustomCategory;
  final bool enabled;

  const CategorySelectorField({
    super.key,
    required this.label,
    required this.hintText,
    required this.selectedCategory,
    required this.categories,
    required this.onCategorySelected,
    this.onAddCustomCategory,
    this.enabled = true,
  });

  Future<void> _showCategorySheet(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                AppStrings.selectCategory,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ...categories.map(
                (category) => ListTile(
                  title: Text(category),
                  trailing: category == selectedCategory
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(category),
                ),
              ),
              if (onAddCustomCategory != null) ...[
                const Divider(height: 24),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text(AppStrings.addCustomCategory),
                  onTap: () => Navigator.of(context).pop('__add_custom__'),
                ),
              ],
            ],
          ),
        );
      },
    );

    if (selected == null) return;

    if (selected == '__add_custom__') {
      onAddCustomCategory?.call();
      return;
    }

    onCategorySelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(text: label),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: enabled ? () => _showCategorySheet(context) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: UiMetrics.cardDecoration(
              color: enabled ? AppColors.surface : AppColors.infoBox,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    selectedCategory ?? hintText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: selectedCategory != null
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
