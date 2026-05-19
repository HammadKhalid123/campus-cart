import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class BrandLockup extends StatelessWidget {
  final double logoSize;

  const BrandLockup({
    super.key,
    this.logoSize = 84,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/branding/uet_logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => SizedBox(
            width: logoSize,
            height: logoSize,
            child: const Icon(
              Icons.school,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}
