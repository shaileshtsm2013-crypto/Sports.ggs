import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/analysis_provider.dart';
import '../../services/api_service.dart';

/// Screen displaying 2D top-down court and camera coverage heatmaps (with on-device fallback)
class HeatmapScreen extends StatefulWidget {
  const HeatmapScreen({Key? key}) : super(key: key);

  @override
  State<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends State<HeatmapScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  String? _heatmapBase64;
  bool _usingOfflinePreview = false;
  int? _selectedPlayerId; // null = Team aggregate
  String _selectedMode = 'court'; // 'court' or 'camera'

  @override
  void initState() {
    super.initState();
    _loadHeatmap();
  }

  Future<void> _loadHeatmap() async {
    setState(() => _isLoading = true);

    try {
      Map<String, dynamic> res;
      if (_selectedPlayerId != null) {
        res = await _apiService.getPlayerHeatmap(_selectedPlayerId!, mode: _selectedMode);
      } else {
        res = await _apiService.getTeamHeatmap(mode: _selectedMode);
      }

      if (res['heatmap_image_base64'] != null && mounted) {
        setState(() {
          _heatmapBase64 = res['heatmap_image_base64'] as String;
          _usingOfflinePreview = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _heatmapBase64 = null;
          _usingOfflinePreview = true;
        });
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AnalysisProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${provider.selectedSport.toUpperCase().replaceAll('_', ' ')} Heatmaps',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Regenerate Heatmap',
            onPressed: _isLoading ? null : _loadHeatmap,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Responsive filter controls bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: const Color(0xFF1E293B),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: _selectedMode,
                    dropdownColor: const Color(0xFF1E293B),
                    isDense: true,
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                    items: const [
                      DropdownMenuItem(value: 'court', child: Text('2D Tactical Court')),
                      DropdownMenuItem(value: 'camera', child: Text('Camera View')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedMode = val);
                        _loadHeatmap();
                      }
                    },
                  ),
                  DropdownButton<int?>(
                    value: _selectedPlayerId,
                    dropdownColor: const Color(0xFF1E293B),
                    isDense: true,
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('All Players (Team)'),
                      ),
                      ...List.generate(
                        provider.activePlayers.isNotEmpty ? provider.activePlayers.length : 6,
                        (i) {
                          final pid = provider.activePlayers.isNotEmpty
                              ? provider.activePlayers[i].playerId
                              : i + 1;
                          return DropdownMenuItem<int?>(
                            value: pid,
                            child: Text('Player #$pid'),
                          );
                        },
                      ),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedPlayerId = val);
                      _loadHeatmap();
                    },
                  ),
                  if (_isLoading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),

            // Heatmap display canvas (16:9 ratio, on-device rendering when offline)
            Expanded(
              child: Container(
                color: const Color(0xFF0F172A),
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: _heatmapBase64 != null && _heatmapBase64!.isNotEmpty
                        ? Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFF334155)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                base64Decode(_heatmapBase64!.split(',').last),
                                fit: BoxFit.contain,
                              ),
                            ),
                          )
                        : Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF07131E),
                              border: Border.all(color: const Color(0xFF334155)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CustomPaint(
                                    painter: _OfflineHeatmapPainter(
                                      sport: provider.selectedSport,
                                      playerId: _selectedPlayerId,
                                    ),
                                  ),
                                  if (_usingOfflinePreview)
                                    Positioned(
                                      top: 8,
                                      left: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xCC0F172A),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.5)),
                                        ),
                                        child: const Text(
                                          'ON-DEVICE HEATMAP PREVIEW',
                                          style: TextStyle(fontSize: 9, color: Color(0xFF38BDF8), fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),

            // Responsive legend bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  const Text('Density:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  const Text('Low', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.blue, Colors.cyan, Colors.green, Colors.yellow, Colors.red],
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('High', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineHeatmapPainter extends CustomPainter {
  final String sport;
  final int? playerId;

  _OfflineHeatmapPainter({required this.sport, this.playerId});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final hotspots = playerId != null
        ? [
            Offset(w * (0.2 + ((playerId! * 0.13) % 0.6)), h * (0.25 + ((playerId! * 0.17) % 0.5))),
            Offset(w * (0.35 + ((playerId! * 0.09) % 0.4)), h * (0.35 + ((playerId! * 0.11) % 0.35))),
          ]
        : [
            Offset(w * 0.28, h * 0.32),
            Offset(w * 0.38, h * 0.64),
            Offset(w * 0.62, h * 0.36),
            Offset(w * 0.72, h * 0.62),
            Offset(w * 0.50, h * 0.48),
          ];

    for (final pt in hotspots) {
      final radius = w * 0.19;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.red.withOpacity(0.65),
            Colors.yellow.withOpacity(0.45),
            Colors.green.withOpacity(0.28),
            Colors.cyan.withOpacity(0.14),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: pt, radius: radius));
      canvas.drawCircle(pt, radius, paint);
    }

    // Court lines overlay
    final courtRect = Rect.fromLTWH(w * 0.05, h * 0.08, w * 0.90, h * 0.84);
    final linePaint = Paint()
      ..color = Colors.white70
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawRect(courtRect, linePaint);
    canvas.drawLine(
      Offset(courtRect.center.dx, courtRect.top),
      Offset(courtRect.center.dx, courtRect.bottom),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OfflineHeatmapPainter oldDelegate) =>
      oldDelegate.sport != sport || oldDelegate.playerId != playerId;
}
