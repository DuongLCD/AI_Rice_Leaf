import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import 'package:dotenv/dotenv.dart';

final _env = DotEnv()..load();
final _secret = _env['JWT_SECRET'] ?? 'CHANGE_ME_SECRET';

String generateToken(int userId, String role) {
  final jwt = JWT({
    'uid': userId,
    'role': role,
  });

  return jwt.sign(
    SecretKey(_secret),
    expiresIn: const Duration(hours: 24),
  );
}

JWT verifyToken(String token) {
  return JWT.verify(token, SecretKey(_secret));
}
