import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/report_data.dart';
import '../../services/analysis_provider.dart';
import '../../services/api_service.dart';
import '../../services/offline_demo_service.dart';

/// Individual Player Performance Dashboard with Time-Series Charts & Biomechanics (mobile-responsive)
class PlayerReportScreen extends StatefulWidget {
  final int playerId;

  const PlayerReportScreen({Key? key, required this.playerId}) : super(key: key);

  @override
  State<PlayerReportScreen> createState() => _PlayerReportScreenState();
}

class _PlayerReportScreenState extends State<PlayerReportScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  PlayerReportData? _report;
  int _activeChartIndex = 0; // 0: Speed, 1: Acceleration, 2: Distance, 3: Jumps

  @override
  void initState() {
    super.initState();
    _fetchPlayerReport();
  }

  Future<void> _fetchPlayerReport() async {
    final sport = Provider.of<AnalysisProvider>(context, listen: false).selectedSport;
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.getLivePlayerReport(widget.playerId);
      if (!mounted) return;
      setState(() {
        _report = PlayerReportData.fromJson(res);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _report = PlayerReportData.fromJson(
          OfflineDemoService.getPlayerReport(widget.playerId, sport),
        );
        _isLoading = false;
      });
    }
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(fontSize: 9.5, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4))),
      );
    }

    final p = _report;
    if (p == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(title: Text('Player #${widget.playerId}')),
        body: const Center(child: Text('Player analytics not available.')),
      );
    }

    final isWide = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        titleSpacing: 8,
        title: Row(
          children: [
            const Icon(Icons.person, color: Color(0xFF06B6D4), size: 20),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'PLAYER ${p.jerseyNumber}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF0284C7).withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF0284C7)),
              ),
              child: Text(
                '${p.team} • ${p.sport.toUpperCase().replaceAll('_', ' ')}',
                style: const TextStyle(fontSize: 9.5, color: Color(0xFF38BDF8), fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF94A3B8)),
            onPressed: _fetchPlayerReport,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Performance Metrics Grid ───────────────────────────────────
              GridView.count(
                crossAxisCount: isWide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: isWide ? 2.0 : 1.85,
                children: [
                  _buildStatCard('Distance', '${p.distanceM.toStringAsFixed(1)} m', Icons.route, const Color(0xFFFBBF24)),
                  _buildStatCard('Max Speed', '${p.maxSpeedMps} m/s', Icons.speed, const Color(0xFFF87171)),
                  _buildStatCard('Avg Speed', '${p.avgSpeedMps} m/s', Icons.directions_run, const Color(0xFF06B6D4)),
                  _buildStatCard('Max Accel', '${p.maxAccelMps2} m/s²', Icons.flash_on, const Color(0xFFA855F7)),
                  _buildStatCard('Jumps', '${p.jumpsCount}', Icons.height, const Color(0xFF38BDF8)),
                  _buildStatCard('Max Jump', '${p.highestJumpCm.toStringAsFixed(1)} cm', Icons.vertical_align_top, const Color(0xFF4ADE80)),
                  _buildStatCard('Avg Jump', '${p.avgJumpHeightCm} cm', Icons.align_vertical_center, const Color(0xFF34D399)),
                  _buildStatCard('Coverage', '${p.courtCoveragePct}%', Icons.grid_view, const Color(0xFFEC4899)),
                ],
              ),
              const SizedBox(height: 20),

              // ── Charts Switcher Tabs (Stacked cleanly on mobile) ───────────
              const Row(
                children: [
                  Icon(Icons.show_chart, color: Color(0xFF06B6D4), size: 18),
                  SizedBox(width: 8),
                  Text('PERFORMANCE CHARTS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildChartTab('Speed', 0),
                    const SizedBox(width: 6),
                    _buildChartTab('Acceleration', 1),
                    const SizedBox(width: 6),
                    _buildChartTab('Distance', 2),
                    const SizedBox(width: 6),
                    _buildChartTab('Jumps', 3),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              Container(
                height: 230,
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: _buildActiveChart(p),
              ),
              const SizedBox(height: 20),

              // ── Jump Timeline Log ──────────────────────────────────────────
              const Row(
                children: [
                  Icon(Icons.height, color: Color(0xFF06B6D4), size: 18),
                  SizedBox(width: 8),
                  Text('JUMP TIMELINE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: p.jumpTimeline.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Center(child: Text('No jumps logged for this player yet.', style: TextStyle(color: Color(0xFF94A3B8)))),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: p.jumpTimeline.length,
                        separatorBuilder: (_, __) => const Divider(color: Color(0xFF334155), height: 1),
                        itemBuilder: (context, index) {
                          final j = p.jumpTimeline[index];
                          return ListTile(
                            dense: true,
                            leading: Text(j.formattedTime,
                                style: const TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold)),
                            title: Text('Jump Height: ${j.heightCm} cm',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                            subtitle: Text('Type: ${j.type.toUpperCase()}',
                                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('${(j.confidence * 100).toInt()}%',
                                  style: const TextStyle(fontSize: 10, color: Colors.greenAccent)),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartTab(String title, int index) {
    final isSel = _activeChartIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _activeChartIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSel ? const Color(0xFF06B6D4) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isSel ? const Color(0xFF06B6D4) : const Color(0xFF334155)),
        ),
        child: Text(
          title,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: isSel ? Colors.black : Colors.white70),
        ),
      ),
    );
  }

  Widget _buildActiveChart(PlayerReportData p) {
    if (_activeChartIndex == 0) {
      return LineSparkChart(
        points: p.speedOverTime,
        color: const Color(0xFF06B6D4),
        unit: 'm/s',
        title: 'Speed Over Time (m/s)',
      );
    } else if (_activeChartIndex == 1) {
      return LineSparkChart(
        points: p.accelerationOverTime,
        color: const Color(0xFFA855F7),
        unit: 'm/s²',
        title: 'Acceleration Over Time (m/s²)',
      );
    } else if (_activeChartIndex == 2) {
      return LineSparkChart(
        points: p.distanceOverTime,
        color: const Color(0xFFFBBF24),
        unit: 'm',
        title: 'Cumulative Distance (m)',
      );
    } else {
      return JumpBarChart(jumps: p.jumpTimeline);
    }
  }
}

class LineSparkChart extends StatelessWidget {
  final List<TimeSeriesPoint> points;
  final Color color;
  final String unit;
  final String title;

  const LineSparkChart({
    Key? key,
    required this.points,
    required this.color,
    required this.unit,
    required this.title,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Center(
        child: Text('No telemetry points recorded yet for $title.', style: const TextStyle(color: Color(0xFF94A3B8))),
      );
    }

    final maxVal = points.map((p) => p.value).reduce(max);
    final minVal = points.map((p) => p.value).reduce(min);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(title,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            Text('Max: ${maxVal.toStringAsFixed(1)} $unit',
                style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: CustomPaint(
            size: Size.infinite,
            painter: _LineSparkPainter(points: points, lineColor: color, maxVal: max(maxVal, 1.0), minVal: minVal),
          ),
        ),
      ],
    );
  }
}

class _LineSparkPainter extends CustomPainter {
  final List<TimeSeriesPoint> points;
  final Color lineColor;
  final double maxVal;
  final double minVal;

  _LineSparkPainter({required this.points, required this.lineColor, required this.maxVal, required this.minVal});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [lineColor.withOpacity(0.3), lineColor.withOpacity(0.0)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = const Color(0xFF334155).withOpacity(0.5)
      ..strokeWidth = 0.5;

    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.length < 2) return;

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final normY = (points[i].value - minVal) / max(0.01, (maxVal - minVal));
      final y = size.height - (normY * size.height * 0.85) - size.height * 0.05;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class JumpBarChart extends StatelessWidget {
  final List<JumpEventData> jumps;

  const JumpBarChart({Key? key, required this.jumps}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (jumps.isEmpty) {
      return const Center(child: Text('No jumps recorded to plot.', style: TextStyle(color: Color(0xFF94A3B8))));
    }

    final maxH = jumps.map((j) => j.heightCm).reduce(max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Flexible(
              child: Text('Jump Height Timeline (cm)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            Text('Max: ${maxH.toStringAsFixed(1)} cm',
                style: const TextStyle(fontSize: 11, color: Color(0xFF4ADE80), fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: jumps.take(16).map((j) {
                final frac = (j.heightCm / max(maxH, 10.0)).clamp(0.08, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${j.heightCm.toInt()}', style: const TextStyle(fontSize: 9, color: Colors.white70)),
                      const SizedBox(height: 4),
                      Container(
                        width: 18,
                        height: 115 * frac,
                        decoration: BoxDecoration(
                          color: const Color(0xFF06B6D4),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(j.formattedTime, style: const TextStyle(fontSize: 8.5, color: Color(0xFF94A3B8))),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
