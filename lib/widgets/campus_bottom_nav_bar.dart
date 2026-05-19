import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';

class CampusBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  static final AuthService _authService = AuthService();
  static final FirestoreService _firestoreService = FirestoreService();

  const CampusBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUser?.uid;

    if (userId == null) {
      return _buildNavBar(currentIndex, onTap, 0);
    }

    return StreamBuilder<int>(
      stream: _firestoreService.getUnreadChatsCountStream(userId: userId),
      builder: (context, snapshot) {
        final unreadChats = snapshot.data ?? 0;
        return _buildNavBar(currentIndex, onTap, unreadChats);
      },
    );
  }

  Widget _buildNavBar(int currentIndex, ValueChanged<int> onTap, int unreadChats) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      selectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      iconSize: 26,
      elevation: 8,
      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home_filled),
          label: 'Home',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.sell_outlined),
          activeIcon: Icon(Icons.sell),
          label: 'Sell',
        ),
        BottomNavigationBarItem(
          icon: _ChatIconWithBadge(unreadCount: unreadChats, isActive: false),
          activeIcon:
              _ChatIconWithBadge(unreadCount: unreadChats, isActive: true),
          label: 'Chats',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}

class _ChatIconWithBadge extends StatelessWidget {
  final int unreadCount;
  final bool isActive;

  const _ChatIconWithBadge({
    required this.unreadCount,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(isActive ? Icons.chat_bubble : Icons.chat_bubble_outline),
        if (unreadCount > 0)
          Positioned(
            right: -8,
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFD92D20),
                borderRadius: BorderRadius.circular(999),
              ),
              constraints: const BoxConstraints(minWidth: 16),
              child: Text(
                unreadCount > 99 ? '99+' : unreadCount.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
