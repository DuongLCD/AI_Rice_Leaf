// lib/presentation/pages/view_schedule_page.dart
// Trang XEM lịch điều trị đã có — chỉ hiển thị, không gọi API tạo mới
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/schedule_model.dart';
import '../../services/schedule_service.dart';
import '../providers/auth_provider.dart';

class ViewSchedulePage extends StatefulWidget {
  /// Truyền trực tiếp model nếu đã có (từ CreateSchedulePage sau khi tạo xong)
  final ScheduleModel? existingSchedule;

  /// Hoặc truyền diseaseRecordId để fetch từ API
  final int? diseaseRecordId;

  /// Tên bệnh để hiển thị AppBar
  final String diseaseName;

  const ViewSchedulePage({
    super.key,
    this.existingSchedule,
    this.diseaseRecordId,
    required this.diseaseName,
  }) : assert(
          existingSchedule != null || diseaseRecordId != null,
          'Phải truyền existingSchedule hoặc diseaseRecordId',
        );

  @override
  State<ViewSchedulePage> createState() => _ViewSchedulePageState();
}

class _ViewSchedulePageState extends State<ViewSchedulePage> {
  final _scheduleService = ScheduleService();

  ScheduleModel? _schedule;
  bool  _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.existingSchedule != null) {
      _schedule = widget.existingSchedule;
    } else {
      _fetchSchedule();
    }
  }

  @override
  void dispose() {
    _scheduleService.dispose();
    super.dispose();
  }

  Future<void> _fetchSchedule() async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = context.read<AuthProvider>().token!;
      final s = await _scheduleService.getByDiseaseRecord(
        token: token,
        diseaseRecordId: widget.diseaseRecordId!,
      );
      if (!mounted) return;
      setState(() {
        _schedule = s;
        _loading  = false;
        if (s == null) _error = 'Chưa có lịch điều trị cho bệnh này.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Lỗi tải lịch: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: AppColors.textDark),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lịch điều trị',
                style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            Text(widget.diseaseName,
                style: const TextStyle(
                    color: AppColors.textLight, fontSize: 11)),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.calendar_today_outlined,
                size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(_error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
          ]),
        ),
      );
    }
    if (_schedule == null) return const SizedBox();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Meta info ───────────────────────────────────────────────
        _metaRow(),
        const Divider(height: 28),

        // ── Risk timeline ────────────────────────────────────────────
        _sectionLabel('Mức độ lây lan dự báo 7 ngày'),
        const SizedBox(height: 10),
        _riskTimeline(_schedule!.riskTimeline),
        const Divider(height: 28),

        // ── Schedule days ────────────────────────────────────────────
        _sectionLabel('Lịch điều trị'),
        const SizedBox(height: 10),
        ..._schedule!.scheduleData.map(_dayCard),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity, height: 48,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng',
                style: TextStyle(color: AppColors.primary, fontSize: 15)),
          ),
        ),
        const SizedBox(height: 20),
      ]),
    );
  }

  Widget _metaRow() {
    final s = _schedule!;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      if (s.growthStage != null)
        _chip(Icons.eco_outlined, _stageName(s.growthStage!), AppColors.primary),
      if (s.month != null)
        _chip(Icons.calendar_month_outlined, 'Tháng ${s.month}', Colors.orange),
      _chip(Icons.access_time_outlined,
          'Tạo ${_formatDate(s.createdAt)}', Colors.grey),
    ]);
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ]),
    );
  }

  Widget _riskTimeline(List<RiskDay> days) {
    return Row(
      children: days.map((d) {
        final c = Color(d.colorValue);
        return Expanded(
          child: Column(children: [
            Container(
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                  color: c, borderRadius: BorderRadius.circular(6)),
              child: Center(
                child: Text('N${d.day}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              d.riskLevel == 'Cao'
                  ? 'Cao'
                  : d.riskLevel == 'Trung bình'
                      ? 'T.bình'
                      : 'Thấp',
              style: TextStyle(fontSize: 9, color: c),
              textAlign: TextAlign.center,
            ),
          ]),
        );
      }).toList(),
    );
  }

  Widget _dayCard(ScheduleDay day) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text('${day.day}',
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(day.title,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textDark)),
            const SizedBox(height: 4),
            Text(day.action,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textLight,
                    height: 1.5)),
            if (day.note != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(day.note!,
                    style: TextStyle(
                        fontSize: 11, color: Colors.amber.shade800)),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _sectionLabel(String t) => Text(t,
      style: const TextStyle(
          fontSize: 11,
          letterSpacing: 0.8,
          color: Colors.grey,
          fontWeight: FontWeight.w500));

  String _stageName(String key) {
    const map = {
      'ma':       'Mạ (0–15 ngày)',
      'de_nhanh': 'Đẻ nhánh',
      'lam_dong': 'Làm đòng',
      'tro_bong': 'Trỗ bông',
      'chin':     'Chín',
    };
    return map[key] ?? key;
  }

  String _formatDate(DateTime dt) {
    final d = dt.toLocal();
    return '${d.day}/${d.month}/${d.year}';
  }
}