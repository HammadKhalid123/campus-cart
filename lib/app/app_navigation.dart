import 'package:flutter/material.dart';

import '../screens/notifications_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void openNotificationsScreen() {
  final navigator = appNavigatorKey.currentState;
  if (navigator == null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      openNotificationsScreen();
    });
    return;
  }

  navigator.push(
    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
  );
}