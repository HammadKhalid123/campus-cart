import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../screens/notifications_screen.dart';
import '../utils/app_colors.dart';
import '../utils/ui_metrics.dart';

class CampusPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool centerTitle;
  final bool showBackButton;
  final bool showNotificationAction;
  final List<Widget> trailingActions;
  final bool showBrandLogo;
  final double? titleSpacing;
  final Color backgroundColor;

  static final AuthService _authService = AuthService();
  static final FirestoreService _firestoreService = FirestoreService();

  const CampusPageAppBar({
    super.key,
    required this.title,
    this.centerTitle = false,
    this.showBackButton = true,
    this.showNotificationAction = false,
    this.trailingActions = const [],
    this.showBrandLogo = true,
    this.titleSpacing,
    this.backgroundColor = AppColors.transparent,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppBar(
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      centerTitle: centerTitle,
      leading: showBackButton
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.foreground),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Row(
        children: [
          if (showBrandLogo) ...[
            Image.asset(
              'assets/branding/uet_logo.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.school,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
      titleSpacing: titleSpacing ?? UiMetrics.tinySpacing,
      leadingWidth: showBackButton ? null : 16,
      actions: [
        if (showNotificationAction)
          _NotificationIconAction(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
        ...trailingActions,
      ],
    );
  }
}

class _NotificationIconAction extends StatelessWidget {
  final VoidCallback onPressed;

  const _NotificationIconAction({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final userId = CampusPageAppBar._authService.currentUser?.uid;

    if (userId == null) {
      return IconButton(
        onPressed: onPressed,
        icon: const Icon(
          Icons.notifications_none,
          color: AppColors.textPrimary,
        ),
      );
    }

    return StreamBuilder<int>(
      stream: CampusPageAppBar._firestoreService
          .getUnreadNotificationsCountStream(userId: userId),
      builder: (context, snapshot) {
        final unread = snapshot.data ?? 0;
        return IconButton(
          onPressed: onPressed,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none,
                color: AppColors.textPrimary,
              ),
              if (unread > 0)
                Positioned(
                  right: -8,
                  top: -6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD92D20),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    constraints: const BoxConstraints(minWidth: 16),
                    child: Text(
                      unread > 99 ? '99+' : unread.toString(),
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
