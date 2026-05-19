import 'package:flutter/widgets.dart';

class Responsive {
  static double maxContentWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1024) return 540;
    if (width >= 600) return 480;
    return width - 32;
  }
}
