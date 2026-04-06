import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';


import '../../models/field_model.dart';
import '../../models/disease_record_model.dart';
import '../../services/disease_service.dart';
import '../../services/schedule_service.dart';

import 'view_schedule_page.dart';

class FieldDetailPage extends StatefulWidget {
  final FieldModel field;

  const FieldDetailPage({super.key, required this.field});

  @override
  State<FieldDetailPage> createState() => _FieldDetailPageState();
}

class _FieldDetailPageState extends State<FieldDetailPage> {
  final DiseaseService  _diseaseService  = DiseaseService();
  final ScheduleService _scheduleService = ScheduleService();

  bool _recordsLoading = true;
  List<DiseaseRecordModel> _records = [];

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  @override
  void dispose() {
    _scheduleService.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    try {
      setState(() => _recordsLoading = true);

      final list = await _diseaseService.getByField(widget.field.id);

      if (!mounted) return;

      setState(() {
        _records = list;
        _recordsLoading = false;
      });
    } catch (e) {
      debugPrint("loadRecords error: $e");
      if (!mounted) return;
      setState(() => _recordsLoading = false);
    }
  }

  // ── Status helpers ─────────────────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status) {
      case 'active':    return const Color(0xFFFF9800); // cam
      case 'recovered': return const Color(0xFF4CAF50); // xanh lá
      case 'incorrect': return const Color(0xFF9E9E9E); // xám
      default:          return const Color(0xFFFF9800);
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'active':    return 'Đang theo dõi';
      case 'recovered': return 'Đã phục hồi';
      case 'incorrect': return 'Nhận diện sai';
      default:          return status;
    }
  }

  // ── Mini dashboard ────────────────────────────────────────────────────────────
  Widget _buildDashboard() {
    final active    = _records.where((r) => r.status == 'active').length;
    final recovered = _records.where((r) => r.status == 'recovered').length;
    final incorrect = _records.where((r) => r.status == 'incorrect').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thống kê bệnh',
          style: TextStyle(fontSize: 11, color: AppColors.textLight),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _dashStat(active,    'Active',    const Color(0xFFFF9800)),
            const SizedBox(width: 8),
            _dashStat(recovered, 'Phục hồi', const Color(0xFF4CAF50)),
            const SizedBox(width: 8),
            _dashStat(incorrect, 'Sai',       const Color(0xFF9E9E9E)),
          ],
        ),
      ],
    );
  }

  Widget _dashStat(int count, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.4), width: 1),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStatus(int id, String status) async {
  try {
    await _diseaseService.updateStatus(
      recordId: id,
      status: status,
    );

    if (!mounted) return;

    Navigator.pop(context); // đóng dialog disease

    await _showSuccessDialog(
      status == "recovered"
          ? "Đã cập nhật trạng thái: Bệnh đã được xử lý."
          : "Đã đánh dấu: AI nhận diện sai.",
    );

    _loadRecords();
  } catch (e) {
    debugPrint("Update status error: $e");
  }
}

  /// ================= DIALOG ADVICE =================
  void _showAdviceDialog(DiseaseRecordModel r) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            constraints: const BoxConstraints(maxHeight: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// IMAGE
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: r.imageUrl.isNotEmpty
                      ? Image.network(
                          r.imageUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          height: 180,
                          color: Colors.grey.shade200,
                          child: const Center(
                            child: Icon(Icons.image_not_supported),
                          ),
                        ),
                ),

                const SizedBox(height: 14),

                /// NAME
                Text(
                  r.diseaseName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),

                const SizedBox(height: 6),

                /// CONFIDENCE
                Row(
                  children: [
                    const Icon(Icons.analytics,
                        size: 16, color: AppColors.textLight),
                    const SizedBox(width: 6),
                    Text(
                      "Tin cậy: ${(r.confidence * 100).toStringAsFixed(1)}%",
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Divider(color: Colors.grey.shade200),

                const SizedBox(height: 8),

                /// AI ADVICE TITLE
                const Text(
                  "AI Advice",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 8),

                /// ADVICE TEXT
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      r.advice ?? "Chưa có lời khuyên.",
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                /// BUTTONS
                Row(
                  children: [
                    /// RECOVERED
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text("Đã xử lý"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _updateStatus(r.id, "recovered"),
                      ),
                    ),

                    const SizedBox(width: 10),

                    /// INCORRECT
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text("Nhận diện sai"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _updateStatus(r.id, "incorrect"),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                const SizedBox(height: 4),

                // Nút xem lịch điều trị
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.calendar_today_outlined,
                        size: 16, color: Colors.white),
                    label: const Text('Xem lịch điều trị',
                        style: TextStyle(color: Colors.white)),
                    onPressed: () => _openSchedule(r),
                  ),
                ),

                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Đóng"),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Mở ViewSchedulePage ──────────────────────────────────────────────────
  Future<void> _openSchedule(DiseaseRecordModel r) async {
    Navigator.pop(context); // đóng dialog advice
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewSchedulePage(
          diseaseRecordId: r.id,
          diseaseName:     r.diseaseName,
        ),
      ),
    );
  }

  Future<void> _showSuccessDialog(String message) async {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
                size: 60,
              ),

              const SizedBox(height: 16),

              const Text(
                "Thành công",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text("OK"),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

  /// ================= RECORD LIST =================
  Widget _recordsSection() {
    if (_recordsLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(60),
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (_records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Text(
            "Chưa có bản ghi bệnh",
            style: TextStyle(color: AppColors.textLight),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _records.length,
      itemBuilder: (context, index) {
        final r = _records[index];

        return GestureDetector(
          onTap: () => _showAdviceDialog(r),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _statusColor(r.status).withOpacity(0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: _statusColor(r.status).withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),

              /// IMAGE
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Image.network(
                    r.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.image_not_supported,
                          size: 24, color: Colors.grey),
                    ),
                  ),
                ),
              ),

              /// NAME + STATUS badge
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      r.diseaseName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _statusColor(r.status).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _statusColor(r.status).withOpacity(0.4),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _statusLabel(r.status),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _statusColor(r.status),
                      ),
                    ),
                  ),
                ],
              ),

              /// INFO
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.analytics_outlined,
                          size: 12, color: AppColors.textLight),
                      const SizedBox(width: 4),
                      Text(
                        'Tin cậy: ${(r.confidence * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.calendar_today_outlined,
                          size: 12, color: AppColors.textLight),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('dd/MM/yyyy').format(r.createdAt.toLocal()),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              trailing: Icon(
                Icons.chevron_right_rounded,
                color: _statusColor(r.status).withOpacity(0.6),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.field;

    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        title: Text(
          f.name.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: _loadRecords,
          )
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _loadRecords,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// HEADER — diện tích + dashboard cùng hàng
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Diện tích card
                  Container(
                    width: 120,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Diện tích',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textLight,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${f.area ?? "--"} ha',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (f.note != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            f.note!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textLight,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Mini dashboard
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: _recordsLoading
                          ? const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : _buildDashboard(),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              const Text(
                "Lịch sử bệnh hại",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              _recordsSection(),
            ],
          ),
        ),
      ),
    );
  }
}