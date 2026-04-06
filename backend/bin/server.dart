import 'dart:async';
import 'dart:io';

import 'package:backend/controllers/schedule_controller.dart';
import 'package:backend/controllers/uploads_controller.dart';
import 'package:backend/repositories/disease_risk_log_repository.dart';
import 'package:backend/repositories/schedule_repository.dart';
import 'package:backend/services/ai_service.dart';
import 'package:backend/services/disease_service.dart';
import 'package:backend/services/open_meteo_service.dart';
import 'package:backend/services/schedule_service.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:dotenv/dotenv.dart';
import 'package:backend/config/database.dart';

// AUTH
import 'package:backend/repositories/user_repository.dart';
import 'package:backend/services/auth_service.dart';
import 'package:backend/services/otp_service.dart';
import 'package:backend/controllers/auth_controller.dart';
import 'package:backend/routes/auth_router.dart';

// WEATHER
import 'package:backend/services/weather_api_service.dart';
import 'package:backend/controllers/weather_controller.dart';
import 'package:backend/routes/weather_router.dart';

// NEWS
import 'package:backend/services/new_paper_service.dart';
import 'package:backend/controllers/new_paper_controller.dart';
import 'package:backend/routes/new_paper_router.dart';

// FIELDS
import 'package:backend/repositories/field_repository.dart';
import 'package:backend/controllers/field_controller.dart';
import 'package:backend/routes/field_router.dart';

// DISEASES
import 'package:backend/repositories/disease_record_repository.dart';
import 'package:backend/repositories/disease_threshold_repository.dart'; 
import 'package:backend/services/disease_risk_service.dart';           
import 'package:backend/controllers/disease_controller.dart';
import 'package:backend/routes/disease_router.dart';

// UPLOAD
import 'package:backend/routes/upload_router.dart';
import 'package:backend/config/ip_config.dart'; 

Future<void> main() async {
  // ================= LOAD ENV =================
  final env = DotEnv()..load();
  final port = int.parse(env['PORT'] ?? '8082');
  final jwtSecret = env['JWT_SECRET']!;

  // ================= AUTO DETECT IP =================
  final serverIP = await getLocalIP();
  setServerIP(serverIP); 
  print('Server IP: $serverIP');
  unawaited(startDiscoveryListener(serverIP, port)); 

  // ================= CONNECT DATABASE =================
  await database.connect();
  final db = database.connection;

  try {
    await AiService.init();
  } catch (e) {
    print('Lỗi khởi tạo Groq AI: $e');
  }

  // ================= DEPENDENCY INJECTION =================

  // AUTH
  final userRepo = UserRepository(db);
  final otpService = OtpService();
  final authService = AuthService(userRepo, otpService);
  final authController = AuthController(authService);

  // WEATHER
  final weatherApi = WeatherApiService();
  final weatherController = WeatherController(weatherApi);
  final openMeteoService = OpenMeteoService();

  // NEWS
  final newsService = NewsService();
  final newsController = NewsController(newsService);

  // FIELDS
  final fieldRepository = FieldRepository(db);
  final fieldController = FieldController(fieldRepository);

// ================= DISEASES =================

  final diseaseRecordRepo = DiseaseRecordRepository(db);
  final diseaseThresholdRepo = DiseaseThresholdRepository(db);
  final diseaseRiskLogRepo = DiseaseRiskLogRepository(db);
  final diseaseRiskService = DiseaseRiskService();
  final diseaseService = DiseaseService(diseaseRecordRepo);


  final diseaseController = DiseaseController(
    recordRepository:    diseaseRecordRepo,
    thresholdRepository: diseaseThresholdRepo,
    riskLogRepository:   diseaseRiskLogRepo,
    weatherService:      openMeteoService,  // Open-Meteo: đồng bộ với ScheduleService
    riskService:         diseaseRiskService,
    userRepo:            userRepo,
    diseaseService:      diseaseService,
  );

// ================= SCHEDULE =================

  final scheduleRepo   = ScheduleRepository(db);
  final scheduleService = ScheduleService(
    scheduleRepo:   scheduleRepo,
    weatherService: openMeteoService,   // Open-Meteo: 7 ngày miễn phí
    riskService:    diseaseRiskService,
    thresholdRepo:  diseaseThresholdRepo,
  );
  final scheduleController = ScheduleController(
    scheduleService: scheduleService,
    scheduleRepo:    scheduleRepo,
  );

  // ================= ROUTER =================
  final router = Router()
    ..mount('/auth/', authRouter(authController, jwtSecret))
    ..mount('/weather', weatherRouter(weatherController))
    ..mount('/news/', newsRouter(newsController))
    ..mount('/fields', fieldRouter(fieldController))
    ..mount('/diseases', diseaseRouter(diseaseController,scheduleController, jwtSecret))
    ..mount('/upload', uploadRouter());

  // ================= GLOBAL ERROR HANDLER =================
final handler = Pipeline()
    .addMiddleware(corsHeaders())
    .addMiddleware(logRequests())
    .addMiddleware(_errorHandler())
    .addHandler(router);

  // ================= START SERVER =================
  final server = await serve(
    handler,
    InternetAddress.anyIPv4,
    port,
  );

  print('Server running on http://${server.address.host}:${server.port}');
}

Middleware _errorHandler() {
  return (Handler innerHandler) {
    return (Request request) async {
      try {
        return await innerHandler(request);
      } catch (e, stack) {
        print('ERROR: $e');
        print(stack);

        return Response.internalServerError(
          body: '{"message": "Internal server error"}',
          headers: {'Content-Type': 'application/json'},
        );
      }
    };
  };
}