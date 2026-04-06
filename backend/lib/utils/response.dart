import 'dart:convert';
import 'package:shelf/shelf.dart';

Response jsonResponse(
  int status,
  dynamic body,
) {
  return Response(
    status,
    body: jsonEncode(body),
    headers: {'Content-Type': 'application/json'},
  );
}

Response success(dynamic data) =>
    jsonResponse(200, {'success': true, 'data': data});

Response badRequest(String message) =>
    jsonResponse(400, {'success': false, 'message': message});

Response unauthorized(String message) =>
    jsonResponse(401, {'success': false, 'message': message});

Response misstoken(String message) =>
    jsonResponse(403, {'success': false, 'message': message});
