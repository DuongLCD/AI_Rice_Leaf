import 'package:flutter/material.dart';

class ReportDiseaseCard extends StatelessWidget {
  final bool loading;
  final Map<String, dynamic>? riskData;

  const ReportDiseaseCard({
    super.key,
    required this.loading,
    this.riskData,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Card(
        color: Color.fromARGB(255, 62, 60, 60),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: CircularProgressIndicator(color: Colors.greenAccent),
          ),
        ),
      );
    }

    if (riskData == null || riskData!.isEmpty) {
      return const Card(
        color: Color.fromARGB(255, 62, 60, 60),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Chưa có dữ liệu nguy cơ thời tiết',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    final topDiseases  = riskData!['top_diseases']  as List<dynamic>? ?? [];
    final healthyEntry = riskData!['healthy']        as Map<String, dynamic>?;
    final message      = riskData!['message']        as String? ?? '';
    final generalAdvice  = riskData!['advice']       as String?;
    final healthyAdvice  = riskData!['healthy_advice'] as String?;
    final weatherSummary = riskData!['weather_summary'] as Map<String, dynamic>?;

    final adviceMap = _parseAdviceByDisease(generalAdvice);

    final bool isHealthy = healthyEntry != null;
    final highestRisk = topDiseases.isNotEmpty
        ? (topDiseases.reduce((a, b) =>
                (a['score'] as num) > (b['score'] as num) ? a : b)[
            'risk_level'] as String? ??
            'Thấp')
        : 'Thấp';

    final Color cardColor;
    final IconData icon;
    final Color iconColor;
    final Color accentColor;

    if (isHealthy && topDiseases.isEmpty) {
      cardColor   = Colors.green[800]!;
      icon        = Icons.eco;
      iconColor   = Colors.greenAccent;
      accentColor = Colors.greenAccent;
    } else if (highestRisk == 'Cao') {
      cardColor   = Colors.red[900]!;
      icon        = Icons.warning_amber_rounded;
      iconColor   = Colors.redAccent;
      accentColor = Colors.redAccent;
    } else if (highestRisk == 'Trung bình') {
      cardColor   = Colors.orange[900]!;
      icon        = Icons.info_outline;
      iconColor   = Colors.orangeAccent;
      accentColor = Colors.orangeAccent;
    } else {
      cardColor   = Colors.grey[800]!;
      icon        = Icons.info_outline;
      iconColor   = Colors.white70;
      accentColor = Colors.white70;
    }

    return Card(
      color: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── HEADER ───────────────────────────────────────────
            Row(
              children: [
                Icon(icon, color: iconColor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isHealthy && topDiseases.isEmpty
                        ? 'LÁ LÚA KHỎE MẠNH'
                        : 'NGUY CƠ $highestRisk',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // ── MESSAGE ──────────────────────────────────────────
            Text(
              message,
              style: TextStyle(color: accentColor, fontSize: 13),
            ),

            // ── WEATHER SUMMARY ──────────────────────────────────
            if (weatherSummary != null) ...[
              const SizedBox(height: 14),
              _WeatherSummaryRow(data: weatherSummary),
            ],

            const SizedBox(height: 14),

            // ── HEALTHY BANNER ───────────────────────────────────
            if (healthyEntry != null)
              _HealthyBanner(
                entry: healthyEntry,
                advice: healthyAdvice ?? 'Hãy duy trì chăm sóc đều đặn để lúa phát triển khỏe mạnh.',
                onTap: (name, level, score, advice) =>
                    _showAdviceDialog(context, name, level, score, advice),
              ),

            // ── DANH SÁCH BỆNH ───────────────────────────────────
            if (topDiseases.isNotEmpty) ...[
              const Text(
                'Các bệnh có nguy cơ (bấm để xem lời khuyên):',
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...topDiseases.map((disease) {
                final name  = disease['vietnamese_name'] as String? ?? 'Không xác định';
                final level = disease['risk_level']      as String? ?? 'Thấp';
                final score = (disease['score'] as num?)?.toDouble() ?? 0.0;

                return _DiseaseRiskItem(
                  name: name,
                  level: level,
                  score: score,
                  details: disease['details'] as Map<String, dynamic>?,
                  onTap: () {
                    final advice = _getAdviceForDisease(name, adviceMap, generalAdvice);
                    _showAdviceDialog(context, name, level, score, advice);
                  },
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  Map<String, String> _parseAdviceByDisease(String? advice) {
    final result = <String, String>{};
    if (advice == null || advice.isEmpty) return result;
    final regex = RegExp(r'\*\*(.*?)\*\*\s*(.*?)(?=\*\*|$)', dotAll: true);
    for (final m in regex.allMatches(advice)) {
      result[m.group(1)!.trim().toLowerCase()] = m.group(2)!.trim();
    }
    return result;
  }

  String _getAdviceForDisease(
      String name, Map<String, String> adviceMap, String? fallback) {
    final lower = name.toLowerCase();
    for (final e in adviceMap.entries) {
      if (e.key.contains(lower) || lower.contains(e.key)) return e.value;
    }
    return fallback ?? 'Chưa có lời khuyên cụ thể cho bệnh này từ AI.';
  }

  void _showAdviceDialog(
    BuildContext context,
    String name,
    String level,
    double score,
    String advice,
  ) {
    final isHealthyName =
        name.toLowerCase().contains('khỏe') ||
        name.toLowerCase().contains('healthy');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E2D24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(name,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isHealthyName
                    ? 'Cây phát triển tốt — Score: ${score.toStringAsFixed(2)}'
                    : 'Mức nguy cơ: $level — Score: ${score.toStringAsFixed(2)}',
                style: TextStyle(
                  color: isHealthyName
                      ? Colors.greenAccent
                      : level == 'Cao'
                          ? Colors.redAccent
                          : level == 'Trung bình'
                              ? Colors.orangeAccent
                              : Colors.greenAccent,
                ),
              ),
              const SizedBox(height: 16),
              const Text('Lời khuyên phòng chống từ AI:',
                  style: TextStyle(
                      color: Colors.white70, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SelectableText(advice,
                  style: const TextStyle(color: Colors.white70, height: 1.5)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng',
                style: TextStyle(color: Colors.greenAccent)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SUB-WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

/// Thanh tóm tắt thời tiết thực tế bên dưới header
class _WeatherSummaryRow extends StatelessWidget {
  final Map<String, dynamic> data;
  const _WeatherSummaryRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final temp = (data['temp_c'] as num?)?.toStringAsFixed(1) ?? '--';
    final hum  = (data['humidity_pct'] as num?)?.toStringAsFixed(0) ?? '--';
    final rain = (data['rainfall_mm'] as num?)?.toStringAsFixed(1) ?? '--';
    final sun  = (data['sunlight_h'] as num?)?.toStringAsFixed(1) ?? '--';
    final lwh  = (data['lwh'] as num?)?.toStringAsFixed(0) ?? '--';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _WeatherChip(icon: Icons.thermostat, label: '$temp°C'),
          _WeatherChip(icon: Icons.water_drop, label: '$hum%'),
          _WeatherChip(icon: Icons.grain, label: '${rain}mm'),
          _WeatherChip(icon: Icons.wb_sunny, label: '${sun}h'),
          _WeatherChip(icon: Icons.opacity, label: '${lwh}h ướt'),
        ],
      ),
    );
  }
}

class _WeatherChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _WeatherChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white54, size: 16),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}

/// Banner lúa khỏe
class _HealthyBanner extends StatelessWidget {
  final Map<String, dynamic> entry;
  final String advice;
  final void Function(String name, String level, double score, String advice) onTap;

  const _HealthyBanner({
    required this.entry,
    required this.advice,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name  = entry['vietnamese_name'] as String? ?? 'Lá lúa khỏe mạnh';
    final level = entry['risk_level']      as String? ?? 'Tốt';
    final score = (entry['score'] as num?)?.toDouble() ?? 0.0;

    return GestureDetector(
      onTap: () => onTap(name, level, score, advice),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.20),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.greenAccent.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.eco_rounded, color: Colors.greenAccent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  // Score bar
                  _ScoreBar(score: score, color: Colors.greenAccent),
                  const SizedBox(height: 2),
                  Text(
                    'Score: ${score.toStringAsFixed(2)} — Điều kiện thuận lợi',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white38, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Item bệnh trong danh sách — có score bar + chi tiết fuzzy
class _DiseaseRiskItem extends StatelessWidget {
  final String name;
  final String level;
  final double score;
  final Map<String, dynamic>? details;
  final VoidCallback onTap;

  const _DiseaseRiskItem({
    required this.name,
    required this.level,
    required this.score,
    required this.onTap,
    this.details,
  });

  @override
  Widget build(BuildContext context) {
    final barColor = level == 'Cao'
        ? Colors.redAccent
        : level == 'Trung bình'
            ? Colors.orangeAccent
            : Colors.blueGrey;

    final bgColor = level == 'Cao'
        ? Colors.red[800]!.withOpacity(0.75)
        : level == 'Trung bình'
            ? Colors.orange[800]!.withOpacity(0.75)
            : Colors.blueGrey[700]!.withOpacity(0.75);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tên + badge level
            Row(
              children: [
                Expanded(
                  child: Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                ),
                _RiskBadge(level: level),
              ],
            ),
            const SizedBox(height: 6),
            // Score bar
            _ScoreBar(score: score, color: barColor),
            const SizedBox(height: 4),
            // Score text + fuzzy breakdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Score: ${score.toStringAsFixed(2)} / 1.00',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                if (details != null)
                  Text(
                    'T:${details!['fT']} H:${details!['fH']} '
                    'R:${details!['fR']} S:${details!['fS']} '
                    'LW:${details!['fLW']}',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 10),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Thanh score trực quan [0 – 1]
class _ScoreBar extends StatelessWidget {
  final double score; // 0.0 – 1.0
  final Color color;
  const _ScoreBar({required this.score, required this.color});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) => Stack(
        children: [
          Container(
            height: 5,
            width: constraints.maxWidth,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Container(
            height: 5,
            width: constraints.maxWidth * score.clamp(0.0, 1.0),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge mức nguy cơ
class _RiskBadge extends StatelessWidget {
  final String level;
  const _RiskBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final color = level == 'Cao'
        ? Colors.red[300]!
        : level == 'Trung bình'
            ? Colors.orange[300]!
            : Colors.blueGrey[300]!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(level,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}