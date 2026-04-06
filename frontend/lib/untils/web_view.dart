import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class PlatformWebView {

  static Future<void> open(
      {required String url}) async {

    if (kIsWeb) {
      final uri = Uri.parse(url);
      await launchUrl(uri,
          webOnlyWindowName: '_blank');
    }
  }

  static bool get isWeb => kIsWeb;
}