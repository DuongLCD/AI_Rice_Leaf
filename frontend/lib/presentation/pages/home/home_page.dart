import 'package:ai_rice_leaf/presentation/providers/filed_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';

import 'package:ai_rice_leaf/models/field_model.dart';
import 'package:ai_rice_leaf/models/new_paper_model.dart';

import 'package:ai_rice_leaf/presentation/pages/field_detail_page.dart';
import 'package:ai_rice_leaf/presentation/pages/field_page.dart';
import 'package:ai_rice_leaf/presentation/pages/profile_page.dart';
import 'package:ai_rice_leaf/presentation/pages/scan_page.dart';

import 'package:ai_rice_leaf/presentation/providers/auth_provider.dart';
import 'package:ai_rice_leaf/presentation/providers/disease_risk_provider.dart';


import 'package:ai_rice_leaf/repository/weather_repository.dart';
import 'package:ai_rice_leaf/services/location_service.dart';
import 'package:ai_rice_leaf/services/new_parper_service.dart';
import 'package:ai_rice_leaf/services/weather_cache_service.dart';
import 'package:ai_rice_leaf/services/weather_service.dart';

import 'widgets/home_location_row.dart';
import 'widgets/weather/weather_card.dart';
import 'widgets/fields/field_section.dart';
import 'widgets/news/new_section.dart';
import 'widgets/report_disease_card.dart';
import '../reports_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  static const Color kBackgroundColor = Color(0xFFF8FAF8);
  static const Color kAccentColor = Color(0xFF2E7D32);
  static const Color kBottomBarColor = Colors.white;
  static const Color kIconInactive = Color(0xFF8A9A8A);

  static const Color kTextPrimary = Color(0xFF1B261E);
  static const Color kTextSecondary = Color(0xFF546E5A);

  final WeatherRepository _weatherRepo = WeatherRepository(
    api: WeatherService(),
    cache: WeatherCacheService(),
  );

  final NewsService _newsService = NewsService();

  bool _loading = true;
  bool _newsLoading = true;

  String _locationName = '';
  double? _temperature;
  String _weatherDescription = "--";
  String _weatherIcon = "";

  int? _humidity;
  int? _clouds;
  String _uv = '';

  int? _aqi;
  double? _pm25;

  List<Map<String, dynamic>> _hourlyData = [];

  List<NewsModel> _newsList = [];

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadAllData();

    Future.microtask(() {
      final auth = context.read<AuthProvider>();
      final fieldProvider = context.read<FieldProvider>();

      final user = auth.currentUser;

      if (user != null) {
        fieldProvider.loadFields(user.id);
      }
    });
  }


  Future<void> _loadAllData() async {
    try {
      setState(() => _loading = true);

      final position = await LocationService.getCurrentPosition();

      await Future.wait([
        _loadWeather(position),
        Provider.of<DiseaseRiskProvider>(context, listen: false).loadRisk(),
      ]);

      await _loadNews();
    } catch (e) {
      debugPrint("Home load error: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadWeather(Position position) async {
    try {
      final weather = await _weatherRepo.loadWeather(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return;

      final current = weather['current'];
      final location = weather['location'];
      final forecast = weather['forecast']?['forecastday'] ?? [];

      // air_quality có thể bị mất type khi qua Hive cache
      // WeatherAPI đặt trong current['air_quality'], một số version đặt trong current trực tiếp
      final airQualityRaw = current['air_quality'];
      final Map<String, dynamic>? airQuality = airQualityRaw is Map
          ? Map<String, dynamic>.from(airQualityRaw)
          : null;

      List<Map<String, dynamic>> hourlyData = [];

      if (forecast.isNotEmpty) {
        final now = DateTime.now();
        final nowHour = now.hour;

        // Lấy giờ hiện tại trở đi từ today, nếu không đủ 6 giờ thì lấy tiếp từ tomorrow
        final todayHours = List<Map<String, dynamic>>.from(
          (forecast[0]['hour'] ?? []).cast<Map<String, dynamic>>(),
        );
        final tomorrowHours = forecast.length > 1
            ? List<Map<String, dynamic>>.from(
                (forecast[1]['hour'] ?? []).cast<Map<String, dynamic>>(),
              )
            : <Map<String, dynamic>>[];

        // Lọc t�� giờ hiện tại trở đi
        final fromNow = todayHours.where((h) {
          final timeStr = h['time'] as String? ?? '';
          final timePart = timeStr.split(' ').length > 1 ? timeStr.split(' ')[1] : '';
          final hour = int.tryParse(timePart.split(':')[0]) ?? 0;
          return hour >= nowHour;
        }).toList();

        // Nếu từ giờ hiện tại đến cuối ngày không đủ 8 giờ, bổ sung từ ngày mai
        final combined = [...fromNow, ...tomorrowHours];
        hourlyData = combined.take(8).toList();
      }

      setState(() {
        _locationName = '${location['name']}, ${location['country']}';
        _temperature = (current['temp_c'] as num?)?.toDouble();
        _weatherDescription = current['condition']?['text'] ?? "--";
        _weatherIcon = current['condition']?['icon'] ?? "";
        _humidity = current['humidity'];
        _clouds = current['cloud'];
        // uv là double từ API — hiển thị gọk không có ".0"
        final uvRaw = current['uv'];
        _uv = uvRaw != null
            ? (uvRaw as num).toInt().toString()
            : '';
        // aqi và pm25 — parse an toàn tránh crash khi cache trả về String
        // Parse an toàn: us-epa-index có thể là int, double, hoặc String sau Hive
        _aqi = airQuality != null
            ? int.tryParse(airQuality['us-epa-index']?.toString().split('.').first ?? '')
            : null;
        _pm25 = airQuality != null
            ? double.tryParse(airQuality['pm2_5']?.toString() ?? '')
            : null;
        _hourlyData = hourlyData;
      });
    } catch (e) {
      debugPrint("Weather error: $e");
    }
  }

  Future<void> _loadNews() async {
    try {
      setState(() => _newsLoading = true);

      final news = await _newsService.fetchNews();

      if (mounted) {
        setState(() {
          _newsList = news;
          _newsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _newsLoading = false);
      }
    }
  }

  Future<void> _onRefresh() async {
    await _loadAllData();

    final auth = context.read<AuthProvider>();
    final fieldProvider = context.read<FieldProvider>();

    if (auth.currentUser != null) {
      await fieldProvider.loadFields(auth.currentUser!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: kTextPrimary),
          bodyLarge: TextStyle(color: kTextPrimary),
          bodyMedium: TextStyle(color: kTextSecondary),
        ),
      ),
      child: Scaffold(
        backgroundColor: kBackgroundColor,
        bottomNavigationBar: _buildBottomBar(),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  HomeLocationRow(
                    loading: _loading,
                    locationName: _locationName,
                  ),

                  const SizedBox(height: 20),

                  WeatherCard(
                    loading: _loading,
                    temperature: _temperature,
                    description: _weatherDescription,
                    icon: _weatherIcon,
                    humidity: _humidity,
                    clouds: _clouds,
                    uv: _uv,
                    aqi: _aqi,
                    pm25: _pm25,
                    hourlyData: _hourlyData,
                  ),

                  const SizedBox(height: 20),

                  Consumer<DiseaseRiskProvider>(
                    builder: (_, provider, __) {
                      return ReportDiseaseCard(
                        loading: provider.isLoading,
                        riskData: provider.riskData,
                      );
                    },
                  ),

                  const SizedBox(height: 28),

                  Consumer<FieldProvider>(
                    builder: (context, fieldProvider, child) {
                      return FieldsSection(
                        loading: fieldProvider.isLoading,
                        fields: fieldProvider.fields,
                        onFieldTap: (FieldModel field) async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FieldDetailPage(field: field),
                            ),
                          );
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 28),

                  NewsSection(
                    loading: _newsLoading,
                    newsList: _newsList,
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      backgroundColor: kBottomBarColor,
      selectedItemColor: kAccentColor,
      unselectedItemColor: kIconInactive,
      type: BottomNavigationBarType.fixed,
      onTap: (index) async {

        if (index == 0) {
          setState(() => _currentIndex = index);
        }

        if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FieldPage()),
          );
        }

        if (index == 2) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ScanPage()),
          );
        }

        if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReportsPage()),
          );
        }

        if (index == 4) {
          final auth = context.read<AuthProvider>();

          if (auth.isLoggedIn) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          }
        }
      },
      items: const [

        BottomNavigationBarItem(
          icon: Icon(Icons.grid_view_outlined),
          activeIcon: Icon(Icons.grid_view),
          label: 'Trang chủ',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.grass_outlined),
          activeIcon: Icon(Icons.grass),
          label: 'Cánh đồng',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.document_scanner),
          label: 'Quét',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.analytics_outlined),
          activeIcon: Icon(Icons.analytics),
          label: 'Báo cáo',
        ),

        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Cá nhân',
        ),
      ],
    );
  }
}