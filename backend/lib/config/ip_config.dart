import 'dart:io';
import 'dart:convert';

// Gọi hàm này khi server khởi động
Future<String> getLocalIP() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLinkLocal: false,
  );
  for (final iface in interfaces) {
    for (final addr in iface.addresses) {
      // Bỏ qua loopback (127.x.x.x)
      if (!addr.isLoopback) return addr.address;
    }
  }
  return '127.0.0.1';
}

// Chạy UDP Discovery listener
Future<void> startDiscoveryListener(String serverIP, int httpPort) async {
  final udpPort = 8083;
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort);
  print('UDP discovery listening on :$udpPort');

  socket.listen((event) {
    if (event == RawSocketEvent.read) {
      final dg = socket.receive();
      if (dg == null) return;
      final msg = String.fromCharCodes(dg.data).trim();
      if (msg == 'DISCOVER') {
        final response = jsonEncode({'ip': serverIP, 'port': httpPort});
        socket.send(response.codeUnits, dg.address, dg.port);
        print('Discovery từ ${dg.address.address} → trả về $serverIP:$httpPort');
      }
    }
  });
}