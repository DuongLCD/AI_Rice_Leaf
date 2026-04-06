import 'package:flutter/material.dart';
import '../pages/scan_page.dart';

class BottomNavHandler {
  static void onTap({
    required BuildContext context,
    required int index,
    required ValueChanged<int> setIndex,
  }) {
    switch (index) {
      case 2: // Scan
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ScanPage()),
        );
        break;

      default:
        setIndex(index);
    }
  }
}
