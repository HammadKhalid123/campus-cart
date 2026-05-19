import 'package:flutter/material.dart';

import 'available_for_exchange_screen.dart';

class MyExchangeScreen extends StatelessWidget {
  const MyExchangeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AvailableForExchangeScreen(initialTab: 2);
  }
}
