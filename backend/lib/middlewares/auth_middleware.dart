import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:dotenv/dotenv.dart';

final _env = DotEnv()..load();
final _secret = _env['JWT_SECRET'] ?? 'CHANGE_ME_SECRET';
Middleware authMiddleware(String secret) {
  return (Handler innerHandler) {
    return (Request request) async {
      print('--- Auth middleware START for path: ${request.url.path} ---');

      final authHeader = request.headers['Authorization'];
      print('Auth header received: $authHeader');

      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        print('Missing or invalid Authorization header');
        return Response(401, body: jsonEncode({'message': 'Thiếu token'}));
      }

      final token = authHeader.substring(7);
      print('Extracted token: $token');

      try {
        final jwt = JWT.verify(token, SecretKey(_secret));
        print('JWT verified successfully');
        print('Full payload: ${jwt.payload}');

        final userIdRaw = jwt.payload['uid'];
        print('Raw uid from payload: $userIdRaw (${userIdRaw.runtimeType})');

        final userId = int.tryParse(userIdRaw.toString());
        if (userId == null) {
          print('Failed to parse uid to int');
          return Response(401, body: jsonEncode({'message': 'Token không chứa user ID hợp lệ'}));
        }

        print('User ID successfully extracted: $userId');

        final updatedRequest = request.change(
          context: {
            ...request.context,
            'user_id': userId,
          },
        );

        print('Context updated with user_id: $userId');
        return await innerHandler(updatedRequest);
      } catch (e, stack) {
        print('Verify token failed: $e');
        print('Stack trace: $stack');
        return Response(401, body: jsonEncode({'message': 'Token không hợp lệ hoặc hết hạn'}));
      } finally {
        print('--- Auth middleware END ---');
      }
    };
  };
}