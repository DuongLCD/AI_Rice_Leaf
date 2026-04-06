import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:mime/mime.dart';

// IP được inject từ server.dart khi khởi động
String? _serverIP;
void setServerIP(String ip) => _serverIP = ip;

Future<Response> uploadImage(Request request) async {
  try {
    Directory('uploads').createSync(recursive: true);

    final contentType = request.headers['content-type'];
    final boundary = contentType!.split("boundary=").last;

    final transformer = MimeMultipartTransformer(boundary);
    final parts = await transformer.bind(request.read()).toList();

    for (final part in parts) {
      final fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";
      final path = "uploads/$fileName";

      final file = File(path);
      final bytes = await part.expand((e) => e).toList();

      await file.writeAsBytes(bytes);

      // Dùng IP động thay vì hardcode
      final host = _serverIP ?? '127.0.0.1';
      final port = 8082;
      return Response.ok(jsonEncode({
        "imageUrl": "http://$host:$port/upload/uploads/$fileName"
      }), headers: {
        "Content-Type": "application/json"
      });
    }

    return Response.badRequest(body: "No file uploaded");
  } catch (e) {
    return Response.internalServerError(body: e.toString());
  }
}