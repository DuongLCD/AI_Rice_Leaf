import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';

class ApiConfig {
  static const int port = 8082;
  static const String _defaultIP = '172.20.10.9'; // Fallback IP mặc định
  static String? _discoveredIP;

  static String get baseUrl {
    if (kIsWeb) return 'http://127.0.0.1:$port';
    if (_discoveredIP != null) return 'http://$_discoveredIP:$port';
    return 'http://$_defaultIP:$port'; // Dùng default thay vì throw lỗi
  }

  /// Gọi 1 lần khi app khởi động (trong main() hoặc initState của splash)
  static Future<void> discover({Duration timeout = const Duration(seconds: 5)}) async {
    if (kIsWeb || _discoveredIP != null) return;

    try {
      final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      // Gửi broadcast
      final msg = 'DISCOVER'.codeUnits;
      socket.send(msg, InternetAddress('255.255.255.255'), 8083);

      // Chờ phản hồi
      await for (final event in socket.timeout(timeout)) {
        if (event == RawSocketEvent.read) {
          final dg = socket.receive();
          if (dg == null) continue;
          final data = jsonDecode(String.fromCharCodes(dg.data));
          _discoveredIP = data['ip'] as String;
          print('Discovered server tại $_discoveredIP');
          break;
        }
      }
      socket.close();
    } catch (e) {
      // Discover thất bại → tự động dùng _defaultIP
      print('Discover thất bại ($e), dùng IP mặc định: $_defaultIP');
    }
  }
}