import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'dart:ui';
import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/core/disease_label_map.dart';
import 'package:ai_rice_leaf/presentation/widgets/field_form_bottom_sheet.dart';
import 'package:ai_rice_leaf/presentation/pages/create_schedule_page.dart';
import 'package:ai_rice_leaf/services/disease_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../services/ai_service.dart';
import '../../services/field_service.dart';
import '../providers/auth_provider.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage>
    with SingleTickerProviderStateMixin {
  final _picker         = ImagePicker();
  final _aiService      = AIService();
  final _fieldService   = FieldService();
  final _diseaseService = DiseaseService();

  Uint8List? _imageBytes;
  File?      _imageFile;
  bool       _loading = false;

  // Tách tiếng Anh (lưu DB, match threshold) vs tiếng Việt (hiển thị UI)
  String? _resultEn;
  String? _resultVi;
  String? _confidence;
  String? _advice;

  late AnimationController _animCtrl;
  late Animation<double>   _scanAnim;

  @override
  void initState() {
    super.initState();
    _initModel();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _scanAnim = Tween<double>(begin: 0.0, end: 1.0).animate(_animCtrl);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _initModel() async {
    try { await _aiService.loadModel(); } catch (_) {}
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _imageFile  = File(picked.path);
      _loading    = true;
      _resultEn = _resultVi = _confidence = _advice = null;
    });
    await _predictDisease();
  }

  Future<void> _predictDisease() async {
    try {
      if (_imageFile == null) return;
      final result     = await _aiService.predict(_imageFile!);
      final diseaseEn  = result['diseaseName'] as String;
      final confidence = result['confidence']  as double;

      setState(() {
        _loading    = false;
        _confidence = (confidence * 100).toStringAsFixed(2);
      });

      if (confidence >= 0.85) {
        final advice = await _aiService.getAdvice(
            diseaseName: diseaseEn, confidence: confidence);
        setState(() {
          _resultEn = diseaseEn;
          _resultVi = toVietnameseName(diseaseEn);
          _advice   = advice;
        });
        _showResultDialog();
      } else {
        _showLowConfidenceDialog(confidence * 100);
      }
    } catch (e) {
      setState(() => _loading = false);
      _snack('Lỗi nhận diện: $e');
    }
  }

  void _showLowConfidenceDialog(double conf) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Không thể dự đoán chính xác'),
        content: Text(
          'Độ chính xác: ${conf.toStringAsFixed(2)}%\n\n'
          'Yêu cầu tối thiểu 85%. Hãy chụp lại ảnh rõ hơn.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _imageBytes = null; _imageFile = null;
                _resultEn = _resultVi = _confidence = null;
              });
            },
            child: const Text('Chụp lại'),
          ),
        ],
      ),
    );
  }

  void _showResultDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Kết quả phân tích',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          // Tên tiếng Việt to, rõ
          Text(_resultVi ?? '',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
          // Tên tiếng Anh nhỏ hơn để tham chiếu
          if (_resultEn != null && _resultEn != _resultVi)
            Text(_resultEn!,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textLight)),
          const SizedBox(height: 8),
          Text('Độ tin cậy: ${_confidence ?? '0'}%',
              style: const TextStyle(color: AppColors.textLight)),
          const SizedBox(height: 16),
          _buildAdviceCard(_advice),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() { _imageBytes = null; _resultEn = _resultVi = null; });
            },
            child: const Text('Hủy',
                style: TextStyle(color: AppColors.textLight)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary, elevation: 0),
            onPressed: () { Navigator.pop(context); _showFieldSelector(); },
            child: const Text('LƯU KẾT QUẢ',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _showFieldSelector() async {
    final auth   = context.read<AuthProvider>();
    final fields = await _fieldService.fetchFields(auth.currentUser!.id);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Chọn ruộng để lưu',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                  color: AppColors.textDark)),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: fields.length,
              itemBuilder: (_, i) {
                final f = fields[i];
                return ListTile(
                  leading: const Icon(Icons.eco_outlined,
                      color: AppColors.primary),
                  title: Text(f.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${f.area ?? 0} ha'),
                  onTap: () { Navigator.pop(context); _saveDisease(f.id); },
                );
              },
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.add_circle_outline,
                color: AppColors.primary),
            title: const Text('Tạo ruộng mới',
                style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold)),
            onTap: () { Navigator.pop(context); _createNewField(); },
          ),
        ]),
      ),
    );
  }

  void _createNewField() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FieldFormBottomSheet(
        title: 'Đăng ký ruộng mới',
        onSuccess: () { _snack('Tạo ruộng thành công!'); _showFieldSelector(); },
      ),
    );
  }

  Future<void> _saveDisease(int fieldId) async {
    try {
      if (_imageFile == null) throw Exception('Chưa có ảnh');

      final diseaseEn  = _resultEn!;
      final diseaseVi  = _resultVi ?? diseaseEn;
      final confidence = double.parse(
          (double.parse(_confidence!) / 100).toStringAsFixed(4));

      // ── 1. Kiểm tra tái phát ─────────────────────────────────
      // getLastRecovered: tìm record status='recovered' gần nhất
      final relapseInfo = await _diseaseService.checkRelapse(
          fieldId: fieldId, diseaseName: diseaseVi);
      if (relapseInfo != null && mounted) {
        final ok = await _showRelapseWarning(relapseInfo);
        if (!ok) return;
      }

      // ── 2. Kiểm tra xu hướng ─────────────────────────────────
      // Backend giờ dùng getLatestActive trước, fallback getLatestAny
      // → đúng cả khi bệnh đang 'active' lẫn khi đang tái phát
      final trendInfo = await _diseaseService.checkTrend(
          fieldId:           fieldId,
          diseaseName:       diseaseVi,
          currentConfidence: confidence);

      // ── 3. Upload ảnh + lưu record ───────────────────────────
      final imageUrl    = await _diseaseService.uploadImage(_imageFile!);
      final savedRecord = await _diseaseService.createRecord(
          fieldId:     fieldId,
          imageUrl:    imageUrl,
          diseaseName: diseaseVi, // lưu tên tiếng Việt cho dễ hiểu, backend không phân biệt
          confidence:  confidence,
          advice:      _advice);

      if (!mounted) return;
      setState(() {
        _imageBytes = null; _imageFile = null;
        _resultEn = _resultVi = _confidence = _advice = null;
      });

      // ── 4. Xác định trạng thái bệnh ──────────────────────────
      // FIX: 3 trường hợp rõ ràng:
      //   - relapseInfo != null          → 'recovered' (tái phát sau lần đã khỏi)
      //   - trendInfo.trend == 'new'     → 'advised'   (lần đầu phát hiện)
      //   - còn lại (improving/worsening/stable) → 'active' (đang theo dõi)
      final String diseaseStatus;
      if (relapseInfo != null) {
        diseaseStatus = 'recovered'; // tái phát
      } else if (trendInfo.trend == 'new') {
        diseaseStatus = 'advised';   // lần đầu, cần tư vấn
      } else {
        diseaseStatus = 'active';    // đang điều trị, có thể improving/worsening/stable
      }

      // ── 5. Dialog hỏi tạo lịch điều trị ─────────────────────
      final shouldCreate = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: const Text('Tạo lịch điều trị?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Đã lưu: $diseaseVi\n'),
              Text(_buildSuccessMessage(trendInfo, relapseInfo)),
              const SizedBox(height: 12),
              const Text('Bạn có muốn tạo lịch điều trị 7 ngày không?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bỏ qua',
                  style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary, elevation: 0),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tạo lịch',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

      if (shouldCreate == true && mounted) {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => CreateSchedulePage(
            diseaseRecordId: savedRecord.id,
            fieldId:         fieldId,
            diseaseNameEn:   diseaseEn,
            diseaseNameVi:   diseaseVi,
            confidence:      confidence,
            status:          diseaseStatus,
            previousAdvice:  relapseInfo?.lastRecord.advice ?? savedRecord.advice,
          ),
        ));
      }
    } catch (e) {
      if (!mounted) return;
      _snack('Lưu thất bại: $e');
    }
  }

  Widget _buildAdviceCard(String? advice) {
  if (advice == null || advice.isEmpty) return const SizedBox();

  // Thử parse JSON
  try {
    final json = jsonDecode(advice) as Map<String, dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _adviceRow(Icons.info_outline_rounded,       Colors.blue,   'Mô tả',      json['description']),
        _adviceRow(Icons.bug_report_outlined,        Colors.orange, 'Nguyên nhân', json['cause']),
        _adviceRow(Icons.healing_rounded,            Colors.red,    'Xử lý',      json['treatment']),
        _adviceRow(Icons.shield_outlined,            Colors.green,  'Phòng ngừa', json['prevention']),
      ],
    );
  } catch (_) {
    // Fallback: plain text
    return Text(advice, textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: AppColors.textLight));
  }
}

Widget _adviceRow(IconData icon, Color color, String label, dynamic value) {
  if (value == null) return const SizedBox();
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold,
                  color: color, letterSpacing: 0.5)),
              const SizedBox(height: 2),
              Text(value.toString(), style: const TextStyle(
                  fontSize: 13, color: AppColors.textDark, height: 1.4)),
            ],
          ),
        ),
      ],
    ),
  );
}

  Future<bool> _showRelapseWarning(RelapseInfo info) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orange),
          SizedBox(width: 8),
          Text('Cảnh báo tái phát'),
        ]),
        content: Text(
          'Ruộng đã từng bị '
          '${toVietnameseName(info.lastRecord.diseaseName)} '
          'và phục hồi ${info.daysSinceRecovered} ngày trước.\n\n'
          'Đây có thể là tái phát. Vẫn muốn lưu?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  String _buildSuccessMessage(TrendInfo trend, RelapseInfo? relapse) {
    final buf = StringBuffer('Đã lưu kết quả vào ruộng!');

    if (trend.trend != 'new') {
      buf.write('\n\n${trend.icon} ${trend.label}');
      if (trend.previousConfidence != null) {
        buf.write(
            ' (lần trước: ${(trend.previousConfidence! * 100).toStringAsFixed(1)}%)');
      }
      if (trend.daysSinceLastScan != null) {
        buf.write('\nCách lần scan trước: ${trend.daysSinceLastScan} ngày');
      }
    }

    if (relapse != null) {
      buf.write(
          '\n\nLưu ý: Tái phát sau ${relapse.daysSinceRecovered} ngày phục hồi.');
    }

    return buf.toString();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: _imageBytes != null
                ? Image.memory(_imageBytes!, fit: BoxFit.cover,
                    color: Colors.black.withOpacity(0.4),
                    colorBlendMode: BlendMode.darken)
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary.withOpacity(0.4),
                          Colors.black
                        ],
                      ),
                    )),
          ),
        ),
        Center(child: _buildScannerOverlay()),
        Positioned(bottom: 50, left: 0, right: 0, child: _buildBottomUI()),
        Positioned(
          top: 0, left: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildScannerOverlay() {
    final sz = MediaQuery.of(context).size.width * 0.8;
    return Stack(alignment: Alignment.center, children: [
      Container(
        width: sz, height: sz,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          border: Border.all(
              color: Colors.white.withOpacity(0.5), width: 2),
          boxShadow: [
            if (_imageBytes != null)
              BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 40, spreadRadius: 2),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(38),
          child: _imageBytes != null
              ? Image.memory(_imageBytes!, fit: BoxFit.cover)
              : Container(
                  color: Colors.white.withOpacity(0.05),
                  child: const Icon(Icons.center_focus_weak,
                      color: Colors.white24, size: 60)),
        ),
      ),
      if (_loading || _imageBytes != null)
        AnimatedBuilder(
          animation: _scanAnim,
          builder: (_, __) => Positioned(
            top: _scanAnim.value * (sz - 2),
            child: Container(
              width: sz, height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.transparent, AppColors.primary, Colors.transparent,
                ]),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.primary.withOpacity(0.8),
                      blurRadius: 10, spreadRadius: 2)
                ],
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _buildBottomUI() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: _imageBytes == null
          ? Row(children: [
              Expanded(child: _glassBtn('CAMERA', Icons.camera_alt,
                  () => _pickImage(ImageSource.camera))),
              const SizedBox(width: 20),
              Expanded(child: _glassBtn('THƯ VIỆN', Icons.image,
                  () => _pickImage(ImageSource.gallery))),
            ])
          : _glassBtn('CHỤP LẠI', Icons.refresh, () {
              setState(() {
                _imageBytes = null;
                _resultEn = _resultVi = null;
              });
            }),
    );
  }

  Widget _glassBtn(String label, IconData icon, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: Colors.white),
                const SizedBox(height: 8),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1)),
              ]),
            ),
          ),
        ),
      );
}