import 'package:ai_rice_leaf/presentation/providers/filed_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/app_theme.dart';
import 'routes/app_routers.dart';
import 'config/api_config.dart'; // <-- thêm

import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/disease_risk_provider.dart';
import 'services/weather_service.dart';
import 'services/weather_cache_service.dart';
import 'repository/weather_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Init Hive
  await Hive.initFlutter();
  await WeatherCacheService.init();

  // ===== TỰ ĐỘNG TÌM SERVER =====
  if (!kIsWeb) {
    try {
      await ApiConfig.discover(timeout: const Duration(seconds: 5));
    } catch (e) {
      // Không tìm thấy server — app vẫn chạy, sẽ báo lỗi khi gọi API
      print('Không thể discover server: $e');
    }
  }

  runApp(
    MultiProvider(
      providers: [
        // ================= AUTH =================
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),

        // ================= SERVICES =================
        Provider<WeatherService>(
          create: (_) => WeatherService(),
        ),

        // ================= FIELD PROVIDER =================
        ChangeNotifierProvider(
          create: (_) => FieldProvider(),
        ),

        Provider<WeatherCacheService>(
          create: (_) => WeatherCacheService(),
        ),

        ChangeNotifierProvider(
          create: (_) => DiseaseRiskProvider()),

        // ================= REPOSITORIES =================
        Provider<WeatherRepository>(
          create: (context) => WeatherRepository(
            api: context.read<WeatherService>(),
            cache: context.read<WeatherCacheService>(),
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.login,
      routes: AppRoutes.routes,
    );
  }
}