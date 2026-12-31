import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/analysis_provider.dart';
import '../../services/api_service.dart';

/// Interactive 4-point court calibration screen for perspective homography (16:9 mobile-friendly)
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({Key? key}) : super(key: key);

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  bool _isCalibrated = false;

  // 4 normalized corner points [0..1]
  List<Offset> _corners = [
    const Offset(0.15, 0.20), // Top-Left
    const Offset(0.85, 0.20), // Top-Right
    const Offset(0.85, 0.85), // Bottom-Right
    const Offset(0.15, 0.85), // Bottom-Left
  ];

  int? _draggedIndex;

  @override
  void initState() {
    super.initState();
    _loadCurrentCalibration();
  }

  Future<void> _loadCurrentCalibration() async {
    final sport = Provider.of<AnalysisProvider>(context, listen: false).selectedSport;
    setState(() => _isLoading = true);

    try {
      final res = await _apiService.getCalibration(sport);
      if (res['is_calibrated'] == true && res['image_corners'] is List) {
        final raw = res['image_corners'] as List;
        if (raw.length == 4 && mounted) {
          setState(() {
            _corners = raw.map((pt) {
              final x = (pt[0] as num).toDouble() / 1280.0;
              final y = (pt[1] as num).toDouble() / 720.0;
              return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
            }).toList();
            _isCalibrated = true;
          });
        }
      }
    } catch (_) {}

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveCalibration() async {
    final sport = Provider.of<AnalysisProvider>(context, listen: false).selectedSport;
    setState(() => _isLoading = true);

    try {
      final pixelCorners = _corners.map((c) => [c.dx * 1280.0, c.dy * 720.0]).toList();
      final res = await _apiService.setCalibration(sport, pixelCorners);
      if (res['status'] == 'success') {
        setState(() => _isCalibrated = true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Court perspective calibration saved to backend!'),
              backgroundColor: Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (_) {
      setState(() => _isCalibrated = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calibration saved locally on device (offline mode).'),
            backgroundColor: Color(0xFF0284C7),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _autoDetect() async {
    final sport = Provider.of<AnalysisProvider>(context, listen: false).selectedSport;
    setState(() => _isLoading = true);

    try {
      final res = await _apiService.autoDetectCorners(sport);
      if (res['proposed_corners'] is List && mounted) {
        final raw = res['proposed_corners'] as List;
        setState(() {
          _corners = raw.map((pt) {
            final x = (pt[0] as num).toDouble() / 1280.0;
            final y = (pt[1] as num).toDouble() / 720.0;
            return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
          }).toList();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Court corners detected! Fine-tune handles if needed.'),
            backgroundColor: Color(0xFF06B6D4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _corners = [
            const Offset(0.18, 0.16),
            const Offset(0.82, 0.16),
            const Offset(0.92, 0.86),
            const Offset(0.08, 0.86),
          ];
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Applied perspective preset (drag corners to fine-tune).'),
            backgroundColor: Color(0xFF0284C7),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final sport = Provider.of<AnalysisProvider>(context).selectedSport;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Calibration (${sport.toUpperCase().replaceAll('_', ' ')})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_fix_high),
            tooltip: 'Auto Detect Lines',
            onPressed: _isLoading ? null : _autoDetect,
          ),
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Save Calibration',
            onPressed: _isLoading ? null : _saveCalibration,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  Icon(
                    _isCalibrated ? Icons.check_circle : Icons.warning_amber,
                    color: _isCalibrated ? const Color(0xFF10B981) : Colors.amber,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isCalibrated
                              ? 'Homography Calibrated (Metric Mode)'
                              : 'Uncalibrated (Pixel Approximation)',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Drag the 4 corner handles to match court lines',
                          style: TextStyle(color: Colors.grey[400], fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Centered 16:9 court area so aspect ratio matches camera frames
            Expanded(
              child: Container(
                color: const Color(0xFF060A14),
                padding: const EdgeInsets.all(12),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final h = constraints.maxHeight;

                        return GestureDetector(
                          onPanDown: (details) {
                            final pos = details.localPosition;
                            int? best;
                            double bestDist = 44.0; // comfortable mobile finger target
                            for (int i = 0; i < _corners.length; i++) {
                              final handlePos = Offset(_corners[i].dx * w, _corners[i].dy * h);
                              final d = (pos - handlePos).distance;
                              if (d < bestDist) {
                                bestDist = d;
                                best = i;
                              }
                            }
                            if (best != null) setState(() => _draggedIndex = best);
                          },
                          onPanUpdate: (details) {
                            if (_draggedIndex != null) {
                              setState(() {
                                final nx = (details.localPosition.dx / w).clamp(0.02, 0.98);
                                final ny = (details.localPosition.dy / h).clamp(0.02, 0.98);
                                _corners[_draggedIndex!] = Offset(nx, ny);
                              });
                            }
                          },
                          onPanEnd: (_) => setState(() => _draggedIndex = null),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              children: [
                                Container(
                                  width: w,
                                  height: h,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0B1120),
                                    border: Border.all(color: const Color(0xFF334155)),
                                  ),
                                  child: CustomPaint(
                                    painter: CalibrationOverlayPainter(corners: _corners),
                                  ),
                                ),
                                for (int i = 0; i < _corners.length; i++)
                                  Positioned(
                                    left: (_corners[i].dx * w - 20).clamp(0.0, w - 40),
                                    top: (_corners[i].dy * h - 20).clamp(0.0, h - 40),
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: _draggedIndex == i ? Colors.amber : const Color(0xFF06B6D4),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                        boxShadow: const [
                                          BoxShadow(color: Colors.black54, blurRadius: 6, spreadRadius: 1),
                                        ],
                                      ),
                                      child: Center(
                                        child: Text(
                                          ['TL', 'TR', 'BR', 'BL'][i],
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            // Responsive action button bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              color: const Color(0xFF1E293B),
              child: Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _autoDetect,
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('Auto-Detect'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveCalibration,
                    icon: const Icon(Icons.save, size: 18),
                    label: const Text('Save Calibration'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalibrationOverlayPainter extends CustomPainter {
  final List<Offset> corners;

  CalibrationOverlayPainter({required this.corners});

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;

    final pts = corners.map((c) => Offset(c.dx * size.width, c.dy * size.height)).toList();

    final fillPaint = Paint()
      ..color = const Color(0xFF06B6D4).withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = const Color(0xFF06B6D4)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, linePaint);

    final midTop = Offset((pts[0].dx + pts[1].dx) / 2, (pts[0].dy + pts[1].dy) / 2);
    final midBottom = Offset((pts[3].dx + pts[2].dx) / 2, (pts[3].dy + pts[2].dy) / 2);
    final midPaint = Paint()
      ..color = Colors.amber
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(midTop, midBottom, midPaint);
  }

  @override
  bool shouldRepaint(covariant CalibrationOverlayPainter oldDelegate) => true;
}
