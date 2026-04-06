import 'package:ai_rice_leaf/models/schedule_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../services/schedule_service.dart';
import '../../services/location_service.dart';
import '../providers/auth_provider.dart';

class CreateSchedulePage extends StatefulWidget {
  final int    diseaseRecordId;
  final int    fieldId;
  final String diseaseNameEn;  // tiếng Anh → gửi backend match threshold
  final String diseaseNameVi;  // tiếng Việt → hiển thị UI
  final double confidence;
  final String status;         // 'advised' | 'recovered'
  /// Advice từ lần scan hiện tại hoặc tái phát trước.
  /// Nếu user để trống field "lần điều trị trước" → dùng cái này làm fallback.
  final String? previousAdvice;

  const CreateSchedulePage({
    super.key,
    required this.diseaseRecordId,
    required this.fieldId,
    required this.diseaseNameEn,
    required this.diseaseNameVi,
    required this.confidence,
    required this.status,
    this.previousAdvice,
  });

  @override
  State<CreateSchedulePage> createState() => _CreateSchedulePageState();
}

class _CreateSchedulePageState extends State<CreateSchedulePage> {
  final _scheduleService   = ScheduleService();
  final _prevTreatmentCtrl = TextEditingController();
  final _notesCtrl         = TextEditingController();

  String? _selectedStage;
  int     _selectedMonth = DateTime.now().month;

  double? _lat;
  double? _lon;
  bool    _gpsLoading = false;
  String  _gpsLabel   = 'Đang lấy vị trí...';

  bool           _loading = false;
  ScheduleModel? _result;

  static const _stages = {
    'ma':       'Mạ (0–15 ngày)',
    'de_nhanh': 'Đẻ nhánh (15–45 ngày)',
    'lam_dong': 'Làm đòng (45–60 ngày)',
    'tro_bong': 'Trỗ bông (60–75 ngày)',
    'chin':     'Chín (75–90+ ngày)',
  };

  @override
  void initState() {
    super.initState();
    // KHÔNG pre-fill — để user tự nhập
    // Nếu để trống sẽ fallback về previousAdvice trong _generate()
    _fetchGps();
  }

  @override
  void dispose() {
    _prevTreatmentCtrl.dispose();
    _notesCtrl.dispose();
    _scheduleService.dispose();
    super.dispose();
  }

  Future<void> _fetchGps() async {
    setState(() { _gpsLoading = true; _gpsLabel = 'Đang lấy vị trí GPS...'; });
    try {
      final pos = await LocationService.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _lat        = pos.latitude;
        _lon        = pos.longitude;
        _gpsLoading = false;
        _gpsLabel   =
            '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _gpsLoading = false; _gpsLabel = 'Không lấy được GPS'; });
    }
  }

  Future<void> _generate() async {
    if (_selectedStage == null) {
      _snack('Vui lòng chọn giai đoạn sinh trưởng');
      return;
    }
    if (_lat == null) {
      await _fetchGps();
      if (_lat == null && mounted) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Không có vị trí GPS'),
            content: const Text(
                'Không lấy được GPS. Sẽ dùng vị trí mặc định.\nVẫn tiếp tục?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Huỷ',
                      style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary, elevation: 0),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Tiếp tục',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }
    }

    // Xác định previousTreatment:
    // User nhập → dùng input; để trống → fallback về advice từ model
    final userInput = _prevTreatmentCtrl.text.trim();
    final previousTreatment =
        userInput.isNotEmpty ? userInput : widget.previousAdvice;

    setState(() => _loading = true);
    try {
      final auth = context.read<AuthProvider>();
      final schedule = await _scheduleService.createSchedule(
        token:             auth.token!,
        diseaseRecordId:   widget.diseaseRecordId,
        fieldId:           widget.fieldId,
        diseaseName:       widget.diseaseNameVi, // tiếng Anh → match threshold
        confidence:        widget.confidence,
        status:            widget.status,
        lat:               _lat ?? 21.0285,
        lon:               _lon ?? 105.8542,
        growthStage:       _selectedStage,
        month:             _selectedMonth,
        previousTreatment: previousTreatment,
        extraNotes: _notesCtrl.text.trim().isEmpty
            ? null : _notesCtrl.text.trim(),
      );
      setState(() { _result = schedule; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) _snack('Lỗi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: const BackButton(color: AppColors.textDark),
        title: const Text('Tạo lịch điều trị',
            style: TextStyle(
                color: AppColors.textDark, fontWeight: FontWeight.bold)),
      ),
      body: _result != null ? _buildResult(_result!) : _buildForm(),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionLabel('Từ kết quả nhận diện'),
        const SizedBox(height: 10),
        Row(children: [
          // Hiển thị tên tiếng Việt
          _chip('Bệnh', widget.diseaseNameVi, AppColors.primary),
          const SizedBox(width: 10),
          _chip('Độ tự tin',
              '${(widget.confidence * 100).toStringAsFixed(1)}%', Colors.orange),
        ]),
        const SizedBox(height: 8),
        _statusBadge(),
        const SizedBox(height: 8),
        _gpsRow(),

        const Divider(height: 28),
        _sectionLabel('Thông tin bổ sung'),
        const SizedBox(height: 14),

        _label('Giai đoạn sinh trưởng *'),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _selectedStage,
          hint: const Text('— chọn giai đoạn —'),
          decoration: _deco(),
          items: _stages.entries
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: (v) => setState(() => _selectedStage = v),
        ),

        const SizedBox(height: 16),
        _label('Tháng hiện tại *'),
        const SizedBox(height: 6),
        _monthGrid(),

        const SizedBox(height: 16),
        _label('Lần điều trị trước'),
        const SizedBox(height: 4),
        // Hiển thị hint về fallback nếu có advice
        if (widget.previousAdvice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(Icons.info_outline, size: 13, color: Colors.blue.shade400),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Để trống sẽ dùng lời khuyên từ kết quả nhận diện',
                  style: TextStyle(fontSize: 11, color: Colors.blue.shade400),
                ),
              ),
            ]),
          ),
        TextField(
          controller: _prevTreatmentCtrl,
          maxLines: 3,
          decoration: _deco().copyWith(
            hintText: widget.previousAdvice != null
                ? 'Để trống để dùng advice từ kết quả scan...'
                : 'VD: Phun thuốc nhóm Strobilurin, hiệu quả trung bình...',
          ),
        ),

        const SizedBox(height: 16),
        _label('Ghi chú thêm (tuỳ chọn)'),
        const SizedBox(height: 6),
        TextField(
          controller: _notesCtrl,
          maxLines: 2,
          decoration: _deco().copyWith(
              hintText: 'VD: Ruộng gần kênh, đang mưa nhiều...'),
        ),

        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity, height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            onPressed: _loading ? null : _generate,
            child: _loading
                ? const SizedBox(width: 22, height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : const Text('Tạo lịch điều trị 7 ngày',
                    style: TextStyle(color: Colors.white, fontSize: 16,
                        fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    );
  }

  Widget _gpsRow() {
    final ok    = _lat != null;
    final color = ok ? Colors.green : (_gpsLoading ? Colors.blue : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Row(children: [
        _gpsLoading
            ? SizedBox(width: 14, height: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 1.5, color: color.shade600))
            : Icon(ok ? Icons.location_on : Icons.location_off,
                size: 14, color: color.shade700),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            _gpsLoading ? 'Đang lấy vị trí GPS...'
                : ok ? 'GPS: $_gpsLabel' : 'GPS thất bại — $_gpsLabel',
            style: TextStyle(fontSize: 11, color: color.shade700),
          ),
        ),
        if (!_gpsLoading)
          GestureDetector(
            onTap: _fetchGps,
            child: Icon(Icons.refresh, size: 16, color: color.shade600),
          ),
      ]),
    );
  }

  Widget _buildResult(ScheduleModel schedule) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionLabel('Mức độ lây lan dự báo 7 ngày'),
        const SizedBox(height: 10),
        _riskTimeline(schedule.riskTimeline),
        const Divider(height: 28),
        _sectionLabel('Lịch điều trị'),
        const SizedBox(height: 10),
        ...schedule.scheduleData.map(_dayCard),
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
            child: const Text('Xong',
                style: TextStyle(color: AppColors.primary, fontSize: 15)),
          ),
        ),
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
                    style: const TextStyle(color: Colors.white,
                        fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              d.riskLevel == 'Cao' ? 'Cao'
                  : d.riskLevel == 'Trung bình' ? 'T.bình' : 'Thấp',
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
                style: const TextStyle(color: AppColors.primary,
                    fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(day.title,
                style: const TextStyle(fontWeight: FontWeight.w600,
                    fontSize: 14, color: AppColors.textDark)),
            const SizedBox(height: 4),
            Text(day.action,
                style: const TextStyle(fontSize: 13,
                    color: AppColors.textLight, height: 1.5)),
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

  Widget _monthGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6, childAspectRatio: 1.6,
        crossAxisSpacing: 6, mainAxisSpacing: 6,
      ),
      itemCount: 12,
      itemBuilder: (_, i) {
        final m = i + 1;
        final sel = m == _selectedMonth;
        return GestureDetector(
          onTap: () => setState(() => _selectedMonth = m),
          child: Container(
            decoration: BoxDecoration(
              color: sel ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                  color: sel ? AppColors.primary : Colors.grey.shade300),
            ),
            child: Center(
              child: Text('T$m',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                      color: sel ? Colors.white : AppColors.textDark)),
            ),
          ),
        );
      },
    );
  }

  Widget _statusBadge() {
    final rel = widget.status == 'recovered';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: rel ? Colors.red.shade50 : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: rel ? Colors.red.shade200 : Colors.blue.shade200),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.circle, size: 8,
            color: rel ? Colors.red.shade600 : Colors.blue.shade600),
        const SizedBox(width: 6),
        Text(rel ? 'Đang tái phát' : 'Đang điều trị',
            style: TextStyle(fontSize: 12,
                color: rel ? Colors.red.shade700 : Colors.blue.shade700)),
      ]),
    );
  }

  Widget _chip(String label, String value, Color color) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(
          fontSize: 10, color: Colors.grey, letterSpacing: 0.8)),
      const SizedBox(height: 3),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Text(value,
            style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.w500, color: color)),
      ),
    ]);
  }

  Widget _sectionLabel(String t) => Text(t,
      style: const TextStyle(fontSize: 11, letterSpacing: 0.8,
          color: Colors.grey, fontWeight: FontWeight.w500));

  Widget _label(String t) => Text(t,
      style: const TextStyle(
          fontSize: 12, color: Colors.grey, letterSpacing: 0.5));

  InputDecoration _deco() => InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary)),
        filled: true, fillColor: Colors.white,
      );

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));
}