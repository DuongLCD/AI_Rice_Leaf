import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:intl/intl.dart';

import '../../config/api_config.dart';
import '../providers/auth_provider.dart';
import '../../models/field_model.dart';
import '../../services/field_service.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> _diseaseRecords = [];
  Map<String, int> _diseaseByDay = {};
  List<Map<String, dynamic>> _riskHistory = [];
  Map<String, int> _riskCount = {'Cao': 0, 'Trung bình': 0, 'Thấp': 0};
  int _healthyCount = 0;

  String? _selectedFieldId;
  DateTimeRange? _dateRange;
  String? _selectedDisease;
  List<FieldModel> _fields = [];
  List<Map<String, dynamic>> _fieldSummary = [];
  bool _summaryLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadFields();
    _loadReports();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- LOGIC GIỮ NGUYÊN ---
  Future<void> _loadFields() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;
    try {
      final fieldService = FieldService();
      final fields = await fieldService.fetchFields(auth.currentUser!.id);
      if (mounted) {
        setState(() => _fields = fields);
        _loadFieldSummary(); // gọi lại sau khi có fields
      }
    } catch (e) {
      debugPrint('Load fields error: $e');
    }
  }

  Future<void> _loadReports() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      if (!auth.isLoggedIn || auth.token == null) {
        setState(() { _error = 'Vui lòng đăng nhập để xem báo cáo'; _isLoading = false; });
        return;
      }

      final token = auth.token!;
      final params = <String, String>{};
      if (_selectedFieldId != null) params['fieldId'] = _selectedFieldId!;
      if (_dateRange != null) {
        params['from'] = DateFormat('yyyy-MM-dd').format(_dateRange!.start);
        params['to'] = DateFormat('yyyy-MM-dd').format(_dateRange!.end);
      }
      if (_selectedDisease != null) params['disease_name'] = _selectedDisease!;

      final query = Uri(queryParameters: params).query;

      final diseaseUrl = Uri.parse('${ApiConfig.baseUrl}/diseases/history?$query');
      final diseaseRes = await http.get(diseaseUrl, headers: {'Authorization': 'Bearer $token'});

      if (diseaseRes.statusCode == 200) {
        final diseaseData = jsonDecode(diseaseRes.body);
        _diseaseRecords = List<Map<String, dynamic>>.from(diseaseData['records']);
        _diseaseByDay = {};
        for (final r in _diseaseRecords) {
          final dateStr = r['createdAt'] as String?;
          if (dateStr != null) {
            final date = DateTime.parse(dateStr);
            final key = DateFormat('yyyy-MM-dd').format(date);
            _diseaseByDay[key] = (_diseaseByDay[key] ?? 0) + 1;
          }
        }
      }

      final riskUrl = Uri.parse('${ApiConfig.baseUrl}/diseases/risk-history?$query');
      final riskRes = await http.get(riskUrl, headers: {'Authorization': 'Bearer $token'});
      
      if (riskRes.statusCode == 200) {
        final riskData = jsonDecode(riskRes.body);
        _riskHistory = List<Map<String, dynamic>>.from(riskData['history']);
        _riskCount = {'Cao': 0, 'Trung bình': 0, 'Thấp': 0};
        _healthyCount = 0;
        for (final log in _riskHistory) {
          final level = log['highest_risk'] as String?;
          if (level != null && _riskCount.containsKey(level)) {
            _riskCount[level] = (_riskCount[level]! + 1);
          }
          if (log['healthy'] != null) _healthyCount++;
        }
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- UI COMPONENTS ---

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline_rounded, color: AppColors.error.withOpacity(0.5), size: 64),
          const SizedBox(height: 16),
          Text('Có lỗi xảy ra', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(_error ?? 'Lỗi không xác định', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textLight)),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: _loadReports,
            child: const Text('Thử lại', style: TextStyle(color: AppColors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadReports,
        color: AppColors.primary,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              title: const Text('BÁO CÁO PHÂN TÍCH', 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark, letterSpacing: 1.2)),
              backgroundColor: AppColors.background,
              floating: true, pinned: true, centerTitle: true, elevation: 0,
            ),
            SliverToBoxAdapter(child: _buildFilterSection()),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(child: _buildTabBar()),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              _error != null ? _buildErrorState() : _buildDiseaseTab(),
              _error != null ? _buildErrorState() : _buildRiskTab(),
              _error != null ? _buildErrorState() : _buildHistoryTab(),
              _buildFieldCompareTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _buildFilterChip(
            label: _dateRange == null ? 'Thời gian' : '${DateFormat('dd/MM').format(_dateRange!.start)} - ${DateFormat('dd/MM').format(_dateRange!.end)}',
            icon: Icons.calendar_today_rounded,
            active: _dateRange != null,
            onTap: _selectDateRange,
          ),
          _buildFilterChip(
            label: _selectedFieldId == null ? 'Tất cả ruộng' : _fields.firstWhere((f) => f.id.toString() == _selectedFieldId).name,
            icon: Icons.grass_rounded,
            active: _selectedFieldId != null,
            onTap: () => _showPicker('Chọn ruộng', _fields.map((f) => f.name).toList(), (val) {
              setState(() => _selectedFieldId = _fields.firstWhere((f) => f.name == val).id.toString());
              _loadReports();
            }, isField: true),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String label, required IconData icon, required bool active, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? AppColors.primary : Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: active ? AppColors.white : AppColors.primary),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: active ? AppColors.white : AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)]),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(borderRadius: BorderRadius.circular(10), color: AppColors.primary),
          labelColor: AppColors.white,
          unselectedLabelColor: AppColors.textLight,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          tabs: const [Tab(text: 'BỆNH HẠI'), Tab(text: 'NGUY CƠ'), Tab(text: 'LỊCH SỬ'), Tab(text: 'RUỘNG')],
        ),
      ),
    );
  }

  Widget _buildDiseaseTab() {
    if (_isLoading) return _buildLoading();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary cards chỉ hiển ở tab Bệnh hại
        if (_diseaseRecords.isNotEmpty) ...[
          _buildSummaryCards(),
          const SizedBox(height: 16),
        ],
        _buildSectionCard(
          title: 'Tần suất phát hiện theo ngày',
          child: SizedBox(
            height: 220,
            child: _diseaseByDay.isEmpty
                ? Center(child: Text('Không có dữ liệu', style: TextStyle(color: AppColors.textLight)))
                : BarChart(_mainBarData()),
          ),
        ),
        const SizedBox(height: 16),
        if (_diseaseRecords.isNotEmpty) ...[
          _buildSectionCard(
            title: 'Bệnh xuất hiện nhiều nhất',
            child: _buildTopDiseases(),
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            title: 'Phân bổ trạng thái',
            child: _buildStatusBreakdown(),
          ),
        ],
      ],
    );
  }

  Widget _buildRiskTab() {
    if (_isLoading) return _buildLoading();
    final bool hasRiskData = _riskCount.values.any((v) => v > 0);
    final int total = _riskCount.values.fold(0, (s, v) => s + v);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // —— 1. Stat cards — chỉ hiển ở tab Nó cơ ——
        Row(
          children: [
            _riskStatCard('Tổng kiểm tra', '$total', Icons.history_rounded, AppColors.primary),
            const SizedBox(width: 8),
            _riskStatCard('Nguy cơ cao', '${_riskCount['Cao']}', Icons.warning_rounded, AppColors.error),
            const SizedBox(width: 8),
            _riskStatCard('Trung bình', '${_riskCount['Trung bình']}', Icons.remove_circle_outline_rounded, Colors.orange),
          ],
        ),
        const SizedBox(height: 16),

        // —— 1b. Healthy banner ——
        if (_healthyCount > 0) ...[
          _buildHealthyBanner(total),
          const SizedBox(height: 16),
        ],

        // —— 2. PieChart bệnh thật ——
        _buildSectionCard(
          title: 'Phân bổ nguy cơ bệnh',
          child: !hasRiskData
              ? SizedBox(
                  height: 120,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bar_chart_rounded, size: 40, color: AppColors.textLight.withOpacity(0.3)),
                        const SizedBox(height: 8),
                        Text('Chưa có dữ liệu nguy cơ', style: TextStyle(color: AppColors.textLight)),
                        const SizedBox(height: 4),
                        Text('Mở tab Thời tiết để ghi nhận', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 48,
                          sections: _riskCount.entries
                              .where((e) => e.value > 0)
                              .map((e) {
                            final color = e.key == 'Cao'
                                ? AppColors.error
                                : e.key == 'Trung bình'
                                    ? Colors.orange
                                    : AppColors.primary;
                            final pct = total > 0 ? (e.value / total * 100).toStringAsFixed(0) : '0';
                            return PieChartSectionData(
                              value: e.value.toDouble(),
                              color: color,
                              title: '$pct%',
                              radius: 54,
                              titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _riskLegendChip(AppColors.error, 'Cao', _riskCount['Cao']!, total),
                        const SizedBox(width: 12),
                        _riskLegendChip(Colors.orange, 'Trung bình', _riskCount['Trung bình']!, total),
                        const SizedBox(width: 12),
                        _riskLegendChip(AppColors.primary, 'Thấp', _riskCount['Thấp']!, total),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 16),

        // —— 3. Top diseases ——
        if (_riskHistory.isNotEmpty) ...[
          _buildSectionCard(
            title: 'Bệnh xuất hiện nhiều trong cảnh báo',
            child: _buildRiskTopDiseases(),
          ),
          const SizedBox(height: 16),
        ],

        // —— 4. Timeline ——
        if (_riskHistory.isNotEmpty)
          _buildSectionCard(
            title: 'Lịch sử kiểm tra gần đây',
            child: _buildRiskTimeline(),
          ),
      ],
    );
  }

  Widget _buildHealthyBanner(int total) {
    final pct = total > 0 ? (_healthyCount / total * 100).toStringAsFixed(0) : '0';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF4CAF50).withOpacity(0.15), shape: BoxShape.circle),
            child: const Icon(Icons.eco_rounded, color: Color(0xFF4CAF50), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Lá lúa khỏe mạnh', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                const SizedBox(height: 2),
                Text('$_healthyCount/$total lần kiểm tra ($pct%) điều kiện thuận lợi', style: const TextStyle(fontSize: 12, color: Color(0xFF388E3C))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$pct%', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
              const Text('an toàn', style: TextStyle(fontSize: 10, color: Color(0xFF388E3C))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _riskStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 9, color: AppColors.textLight), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _riskLegendChip(Color color, String label, int count, int total) {
    final pct = total > 0 ? (count / total * 100).toStringAsFixed(0) : '0';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text('$label ($pct%)', style: const TextStyle(fontSize: 12, color: AppColors.textLight)),
      ],
    );
  }

  Widget _buildRiskTopDiseases() {
    final diseaseCount = <String, int>{};
    final diseaseMaxRisk = <String, String>{};
    final diseaseIsHealthy = <String, bool>{};

    for (final log in _riskHistory) {
      // Bệnh thật từ top_diseases
      final topDiseases = log['top_diseases'] as List<dynamic>? ?? [];
      for (final d in topDiseases) {
        final name = d['vietnamese_name'] as String? ?? d['dataset_name'] as String? ?? 'Không rõ';
        final risk = d['risk_level'] as String? ?? 'Thấp';
        diseaseCount[name] = (diseaseCount[name] ?? 0) + 1;
        diseaseIsHealthy[name] = false;
        final current = diseaseMaxRisk[name];
        if (current == null || _riskPriority(risk) > _riskPriority(current)) {
          diseaseMaxRisk[name] = risk;
        }
      }
      // Lúú khỏe mạnh từ healthy field
      final healthy = log['healthy'] as Map<String, dynamic>?;
      if (healthy != null) {
        final name = healthy['vietnamese_name'] as String? ?? 'Lá lúa khỏe mạnh';
        diseaseCount[name] = (diseaseCount[name] ?? 0) + 1;
        diseaseIsHealthy[name] = true;
        diseaseMaxRisk[name] = 'Khỏe mạnh';
      }
    }

    if (diseaseCount.isEmpty) return Center(child: Text('Chưa có dữ liệu', style: TextStyle(color: AppColors.textLight)));
    final sorted = diseaseCount.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();
    final maxVal = top.first.value.toDouble();

    return Column(
      children: top.asMap().entries.map((entry) {
        final i = entry.key;
        final e = entry.value;
        final pct = e.value / maxVal;
        final isHealthy = diseaseIsHealthy[e.key] ?? false;
        final riskLevel = diseaseMaxRisk[e.key] ?? 'Thấp';
        final riskColor = isHealthy
            ? const Color(0xFF2E7D32)   // xanh lá đậm cho healthy
            : riskLevel == 'Cao' ? AppColors.error
            : riskLevel == 'Trung bình' ? Colors.orange
            : AppColors.primary;
        final badgeLabel = isHealthy ? 'Khỏe mạnh' : riskLevel;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              SizedBox(width: 22, child: Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: riskColor))),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isHealthy)
                          const Icon(Icons.eco_rounded, size: 13, color: Color(0xFF2E7D32)),
                        if (isHealthy) const SizedBox(width: 4),
                        Expanded(child: Text(e.key, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isHealthy ? const Color(0xFF2E7D32) : AppColors.textDark), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: riskColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                          child: Text(badgeLabel, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: riskColor)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: pct, backgroundColor: riskColor.withOpacity(0.1), valueColor: AlwaysStoppedAnimation(riskColor), minHeight: 6))),
                        const SizedBox(width: 8),
                        Text('${e.value} lần', style: TextStyle(fontSize: 11, color: riskColor, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  int _riskPriority(String level) {
    if (level == 'Cao') return 2;
    if (level == 'Trung bình') return 1;
    return 0;
  }

  Widget _buildRiskTimeline() {
    final recent = _riskHistory.take(10).toList();
    return Column(
      children: recent.asMap().entries.map((entry) {
        final i = entry.key;
        final log = entry.value;
        final level = log['highest_risk'] as String? ?? 'Thấp';
        final hasHealthy = log['healthy'] != null;
        final color = level == 'Cao' ? AppColors.error : level == 'Trung bình' ? Colors.orange : AppColors.primary;
        final icon = level == 'Cao' ? Icons.warning_rounded : level == 'Trung bình' ? Icons.remove_circle_outline_rounded : Icons.check_circle_outline_rounded;
        DateTime? date;
        try { date = DateTime.parse(log['recorded_at'] as String? ?? ''); } catch (_) {}
        final dateStr = date != null ? DateFormat('dd/MM/yyyy HH:mm').format(date) : '—';
        final topDiseases = log['top_diseases'] as List<dynamic>? ?? [];
        final diseaseNames = topDiseases.take(2).map((d) => d['vietnamese_name'] as String? ?? '').where((s) => s.isNotEmpty).join(', ');
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(width: 28, height: 28, decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle), child: Icon(icon, size: 14, color: color)),
                if (i < recent.length - 1) Container(width: 1.5, height: 52, color: Colors.grey.shade200),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                          child: Text(level, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
                        ),
                        if (hasHealthy) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0xFF4CAF50).withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                            child: const Text('Lúa khỏe', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                          ),
                        ],
                        const Spacer(),
                        Text(dateStr, style: const TextStyle(fontSize: 10, color: AppColors.textLight)),
                      ],
                    ),
                    if (diseaseNames.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(diseaseNames, style: const TextStyle(fontSize: 11, color: AppColors.textLight), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _historyStatusBadge(String status) {
    Color color;
    String label;
    switch (status) {
      case 'active':    color = const Color(0xFFFF9800); label = 'Theo dõi'; break;
      case 'recovered': color = const Color(0xFF4CAF50); label = 'Phục hồi'; break;
      case 'incorrect': color = const Color(0xFF9E9E9E); label = 'AI sai';   break;
      default:          color = AppColors.primary;       label = status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }


  Widget _buildHistoryTab() {
    if (_isLoading) return _buildLoading();
    if (_diseaseRecords.isEmpty) return Center(child: Text('Lịch sử trống', style: TextStyle(color: AppColors.textLight)));
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _diseaseRecords.length,
      itemBuilder: (context, index) {
        final r = _diseaseRecords[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.white, 
            borderRadius: BorderRadius.circular(16), 
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))]
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    r['diseaseName'] ?? 'Không rõ',
                    style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                _historyStatusBadge(r['status'] as String? ?? 'active'),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Ngày: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(r['createdAt']))} · ${(r['confidence'] as num?) != null ? ((r['confidence'] as num).toDouble() * 100).toStringAsFixed(1) : '?'}%',
                style: const TextStyle(color: AppColors.textLight, fontSize: 12),
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ),
        );
      },
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: AppColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 24),
        child,
      ]),
    );
  }

  BarChartData _mainBarData() {
    final sortedDays = _diseaseByDay.keys.toList()..sort();
    return BarChartData(
      gridData: const FlGridData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (val, meta) => Text(val.toInt().toString(), style: const TextStyle(color: AppColors.textLight, fontSize: 10)))),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, meta) {
          if (val.toInt() >= sortedDays.length) return const SizedBox();
          return Padding(padding: const EdgeInsets.only(top: 8), child: Text(sortedDays[val.toInt()].substring(8), style: const TextStyle(color: AppColors.textLight, fontSize: 10)));
        })),
      ),
      borderData: FlBorderData(show: false),
      barGroups: List.generate(sortedDays.length, (i) => BarChartGroupData(x: i, barRods: [
        BarChartRodData(toY: _diseaseByDay[sortedDays[i]]!.toDouble(), color: AppColors.primary, width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))
      ])),
    );
  }

  // ================= LOAD FIELD SUMMARY =================
  Future<void> _loadFieldSummary() async {
    if (_fields.isEmpty) return;
    if (!mounted) return;
    setState(() => _summaryLoading = true);

    try {
      final auth = context.read<AuthProvider>();
      if (!auth.isLoggedIn || auth.token == null) return;

      final fieldIds = _fields.map((f) => f.id.toString()).join(',');
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/diseases/summary?fieldIds=$fieldIds',
      );
      final res = await http.get(
        uri,
        headers: {'Authorization': 'Bearer ${auth.token}'},
      );

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        setState(() {
          _fieldSummary = List<Map<String, dynamic>>.from(data['data']);
        });
      }
    } catch (e) {
      debugPrint('loadFieldSummary error: \$e');
    } finally {
      if (mounted) setState(() => _summaryLoading = false);
    }
  }

  // ================= TAB SO SÁNH RUỘNG =================
  Widget _buildFieldCompareTab() {
    if (_summaryLoading) return _buildLoading();

    if (_fieldSummary.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grass_outlined,
                size: 56, color: AppColors.textLight.withOpacity(0.4)),
            const SizedBox(height: 12),
            const Text('Chưa có dữ liệu ruộng',
                style: TextStyle(color: AppColors.textLight)),
          ],
        ),
      );
    }

    // Sắp xếp theo active nhiều nhất → cần chú ý nhất
    final sorted = [..._fieldSummary]
      ..sort((a, b) => (b['active'] as int).compareTo(a['active'] as int));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header tổng toàn farm
        _buildFarmOverview(),
        const SizedBox(height: 16),
        // Card từng ruộng
        ...sorted.map((s) => _buildFieldCompareCard(s)),
      ],
    );
  }

  Widget _buildFarmOverview() {
    final totalScan   = _fieldSummary.fold<int>(0, (s, r) => s + (r['total']     as int));
    final totalActive = _fieldSummary.fold<int>(0, (s, r) => s + (r['active']    as int));
    final totalRec    = _fieldSummary.fold<int>(0, (s, r) => s + (r['recovered'] as int));
    final totalInc    = _fieldSummary.fold<int>(0, (s, r) => s + (r['incorrect'] as int));
    final farmAccuracy = totalScan > 0
        ? ((totalScan - totalInc) / totalScan * 100).toStringAsFixed(1)
        : '0.0';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.agriculture_rounded,
                  color: AppColors.primary, size: 18),
              const SizedBox(width: 6),
              Text(
                'Tổng quan ${_fields.length} ruộng',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _farmStat('$totalScan', 'Tổng scan',   AppColors.primary),
              _farmStat('$totalActive', 'Active',    const Color(0xFFFF9800)),
              _farmStat('$totalRec', 'Phục hồi',    const Color(0xFF4CAF50)),
              _farmStat('$farmAccuracy%', 'Độ chính xác AI', AppColors.primary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _farmStat(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(label,
              style: const TextStyle(fontSize: 9, color: AppColors.textLight),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildFieldCompareCard(Map<String, dynamic> s) {
    final fieldId   = s['fieldId'] as int;
    final total     = s['total']     as int;
    final active    = s['active']    as int;
    final recovered = s['recovered'] as int;
    final incorrect = s['incorrect'] as int;
    final accuracy  = s['aiAccuracy'] as double;
    final topDisease = s['topDisease'] as String;
    final avgConf   = ((s['avgConfidence'] as double) * 100).toStringAsFixed(1);

    // Tìm tên ruộng từ _fields
    final fieldName = _fields
        .firstWhere((f) => f.id == fieldId,
            orElse: () => FieldModel(id: fieldId, name: 'Ruộng #$fieldId', userId: 0, createdAt: DateTime.now()))
        .name;

    // Màu cảnh báo theo active
    final alertColor = active > 2
        ? const Color(0xFFE53935)
        : active > 0
            ? const Color(0xFFFF9800)
            : const Color(0xFF4CAF50);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: alertColor.withOpacity(0.35), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tên ruộng + alert badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    fieldName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.textDark),
                  ),
                ),
                if (active > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: alertColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: alertColor.withOpacity(0.4), width: 1),
                    ),
                    child: Text(
                      '$active đang active',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: alertColor),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Progress bars
            _compareBar('Active',    active,    total, const Color(0xFFFF9800)),
            const SizedBox(height: 6),
            _compareBar('Phục hồi', recovered, total, const Color(0xFF4CAF50)),
            const SizedBox(height: 6),
            _compareBar('AI sai',   incorrect, total, const Color(0xFF9E9E9E)),

            const Divider(height: 16),

            // Bottom info
            Row(
              children: [
                const Icon(Icons.bug_report_outlined,
                    size: 13, color: AppColors.textLight),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Bệnh phổ biến: $topDisease',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textLight),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.analytics_outlined,
                    size: 13, color: AppColors.textLight),
                const SizedBox(width: 4),
                Text(
                  'Conf: ${avgConf}%  ·  AI: ${accuracy.toStringAsFixed(1)}%',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textLight),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _compareBar(String label, int value, int total, Color color) {
    final pct = total > 0 ? value / total : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(label,
              style:
                  const TextStyle(fontSize: 11, color: AppColors.textLight)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: color.withOpacity(0.12),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 7,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 22,
          child: Text('$value',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold, color: color),
              textAlign: TextAlign.right),
        ),
      ],
    );
  }

  Widget _buildLoading() => const Center(child: CircularProgressIndicator(color: AppColors.primary));
  

  // ── Summary cards (ưu tiên 1) ─────────────────────────────────────────────
  Widget _buildSummaryCards() {
    final total     = _diseaseRecords.length;
    final active    = _diseaseRecords.where((r) => r['status'] == 'active').length;
    final recovered = _diseaseRecords.where((r) => r['status'] == 'recovered').length;
    final incorrect = _diseaseRecords.where((r) => r['status'] == 'incorrect').length;

    return Row(
      children: [
        _summaryCard('Tổng scan', total,     Icons.document_scanner_outlined, AppColors.primary),
        const SizedBox(width: 8),
        _summaryCard('Đang theo dõi', active, Icons.warning_amber_rounded,    const Color(0xFFFF9800)),
        const SizedBox(width: 8),
        _summaryCard('Phục hồi',  recovered, Icons.check_circle_outline,      const Color(0xFF4CAF50)),
        const SizedBox(width: 8),
        _summaryCard('AI sai',    incorrect, Icons.cancel_outlined,            const Color(0xFF9E9E9E)),
      ],
    );
  }

  Widget _summaryCard(String label, int value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25), width: 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: AppColors.textLight),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ── Top disease (ưu tiên 2) ───────────────────────────────────────────────
  Widget _buildTopDiseases() {
    final count = <String, int>{};
    for (final r in _diseaseRecords) {
      final name = r['diseaseName'] as String? ?? 'Không rõ';
      count[name] = (count[name] ?? 0) + 1;
    }
    if (count.isEmpty) return const SizedBox();

    final sorted = count.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();
    final maxVal = top.first.value.toDouble();

    return Column(
      children: top.asMap().entries.map((entry) {
        final i = entry.key;
        final e = entry.value;
        final pct = e.value / maxVal;
        final colors = [
          AppColors.primary,
          const Color(0xFF4CAF50),
          const Color(0xFFFF9800),
          const Color(0xFF9C27B0),
          const Color(0xFF9E9E9E),
        ];
        final color = colors[i % colors.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.key,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: color.withOpacity(0.12),
                              valueColor: AlwaysStoppedAnimation(color),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${e.value} lần',
                          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── Status breakdown (ưu tiên 2) ─────────────────────────────────────────
  Widget _buildStatusBreakdown() {
    final total     = _diseaseRecords.length;
    if (total == 0) return const SizedBox();
    final active    = _diseaseRecords.where((r) => r['status'] == 'active').length;
    final recovered = _diseaseRecords.where((r) => r['status'] == 'recovered').length;
    final incorrect = _diseaseRecords.where((r) => r['status'] == 'incorrect').length;
    final aiAccuracy = total > 0 ? ((total - incorrect) / total * 100) : 0.0;

    return Column(
      children: [
        _statusRow('Đang theo dõi', active,    total, const Color(0xFFFF9800)),
        const SizedBox(height: 8),
        _statusRow('Đã phục hồi',  recovered, total, const Color(0xFF4CAF50)),
        const SizedBox(height: 8),
        _statusRow('AI nhận sai',   incorrect, total, const Color(0xFF9E9E9E)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Độ chính xác AI', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark)),
              Text(
                '${aiAccuracy.toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusRow(String label, int value, int total, Color color) {
    final pct = total > 0 ? value / total : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textLight)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: color.withOpacity(0.12),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context, firstDate: DateTime(2023), lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: AppColors.primary, onPrimary: AppColors.white, surface: AppColors.white, onSurface: AppColors.textDark)),
        child: child!),
    );
    if (picked != null) { setState(() => _dateRange = picked); _loadReports(); }
  }

  void _showPicker(String title, List<String> options, Function(String) onSelect, {bool isField = false}) {
    showModalBottomSheet(
      context: context, backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            if (isField) ListTile(
              leading: const Icon(Icons.all_inclusive_rounded, color: AppColors.primary),
              title: const Text('Tất cả ruộng', style: TextStyle(fontWeight: FontWeight.bold)), 
              onTap: () { setState(() => _selectedFieldId = null); _loadReports(); Navigator.pop(context); }
            ),
            ...options.map((opt) => ListTile(
              leading: const Icon(Icons.grass_rounded, color: AppColors.textLight),
              title: Text(opt), 
              onTap: () { onSelect(opt); Navigator.pop(context); }
            )),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _SliverAppBarDelegate({required this.child});
  @override double get minExtent => 60;
  @override double get maxExtent => 60;
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;
  @override bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}