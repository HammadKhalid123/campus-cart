import 'package:flutter/material.dart';

import '../screens/chats_screen.dart';
import '../screens/edit_profile_screen.dart';
import '../screens/home_screen.dart';
import '../screens/sell_screen.dart';

class BottomNavHelper {
  static Future<void> handleTap(
    BuildContext context,
    int index, {
    int? currentIndex,
  }) async {
    if (currentIndex != null && currentIndex == index) return;

    switch (index) {
      case 0:
        await Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
        return;
      case 1:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SellScreen()),
        );
        return;
      case 2:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ChatsScreen()),
        );
        return;
      case 3:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const EditProfileScreen()),
        );
        return;
      default:
        return;
    }
  }
}
