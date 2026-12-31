import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../models/player.dart';
import 'player_overlay.dart';

/// Live MJPEG camera video view with automatic 16:9 On-Device court simulation
/// when running standalone without a PC backend.
class CameraView extends StatelessWidget {
  final bool isRunning;
  final bool isDemoMode;
  final String sport;
  final List<PlayerTrack> players;
  final bool showSkeleton;
  final bool showBoxes;
  final bool showTrails;
  final String? streamUrl;

  const CameraView({
    Key? key,
    required this.isRunning,
    this.isDemoMode = false,
    this.sport = 'volleyball',
    this.players = const [],
    this.showSkeleton = true,
    this.showBoxes = true,
    this.showTrails = true,
    this.streamUrl,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!isRunning) {
      return Container(
        color: const Color(0xFF090E1A),
        width: double.infinity,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.videocam_off, size: 48, color: Colors.white38),
                SizedBox(height: 10),
                Text(
                  'Camera Feed Inactive',
                  style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6),
                Text(
                  'Tap Start Feed for live tracking (auto-runs on-device if offline)',
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isDemoMode) {
      return _buildSimulatedCourt();
    }

    final url = streamUrl ?? AppConstants.mjpegLiveUrl;
    return Container(
      color: Colors.black,
      width: double.infinity,
      child: Center(
        child: Image.network(
          url,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) {
            return _buildSimulatedCourt();
          },
        ),
      ),
    );
  }

  Widget _buildSimulatedCourt() {
    return Container(
      color: const Color(0xFF07131E),
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _CourtBackgroundPainter(sport: sport),
              ),
              CustomPaint(
                painter: PlayerOverlayPainter(
                  players: players,
                  videoWidth: 1280,
                  videoHeight: 720,
                  showBoxes: showBoxes,
                  showTrails: showTrails,
                  showSkeleton: showSkeleton,
                ),
              ),
              Positioned(
                top: 8,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xCC0F172A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.6)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.offline_bolt, color: Color(0xFF10B981), size: 12),
                      SizedBox(width: 4),
                      Text(
                        'ON-DEVICE SIM',
                        style: TextStyle(
                          color: Color(0xFF4ADE80),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CourtBackgroundPainter extends CustomPainter {
  final String sport;

  _CourtBackgroundPainter({required this.sport});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final courtRect = Rect.fromLTWH(w * 0.05, h * 0.08, w * 0.90, h * 0.84);
    final fillColor = sport == 'kabaddi'
        ? const Color(0xFF1A241A)
        : sport == 'kho_kho'
            ? const Color(0xFF231D16)
            : const Color(0xFF0E2235);

    canvas.drawRect(courtRect, Paint()..color = fillColor);

    final linePaint = Paint()
      ..color = const Color(0xAA94A3B8)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    canvas.drawRect(courtRect, linePaint);

    // Center line
    canvas.drawLine(
      Offset(courtRect.center.dx, courtRect.top),
      Offset(courtRect.center.dx, courtRect.bottom),
      Paint()
        ..color = sport == 'volleyball' ? const Color(0xCC06B6D4) : const Color(0xCCF59E0B)
        ..strokeWidth = 2.2,
    );

    if (sport == 'volleyball') {
      // Attack lines (3m from center)
      final dx = courtRect.width * 0.167;
      canvas.drawLine(Offset(courtRect.center.dx - dx, courtRect.top), Offset(courtRect.center.dx - dx, courtRect.bottom), linePaint);
      canvas.drawLine(Offset(courtRect.center.dx + dx, courtRect.top), Offset(courtRect.center.dx + dx, courtRect.bottom), linePaint);
    } else if (sport == 'kabaddi') {
      // Baulk & bonus lines
      final baulkDx = courtRect.width * 0.25;
      final bonusDx = courtRect.width * 0.34;
      for (final sign in [-1.0, 1.0]) {
        canvas.drawLine(
          Offset(courtRect.center.dx + sign * baulkDx, courtRect.top),
          Offset(courtRect.center.dx + sign * baulkDx, courtRect.bottom),
          linePaint,
        );
        canvas.drawLine(
          Offset(courtRect.center.dx + sign * bonusDx, courtRect.top),
          Offset(courtRect.center.dx + sign * bonusDx, courtRect.bottom),
          Paint()
            ..color = const Color(0x88EF4444)
            ..strokeWidth = 1.2,
        );
      }
      // Lobbies
      final lobbyH = courtRect.height * 0.10;
      canvas.drawLine(Offset(courtRect.left, courtRect.top + lobbyH), Offset(courtRect.right, courtRect.top + lobbyH), linePaint);
      canvas.drawLine(Offset(courtRect.left, courtRect.bottom - lobbyH), Offset(courtRect.right, courtRect.bottom - lobbyH), linePaint);
    } else if (sport == 'kho_kho') {
      // Central lane + cross lanes
      final laneH = courtRect.height * 0.08;
      canvas.drawLine(
        Offset(courtRect.left, courtRect.center.dy - laneH / 2),
        Offset(courtRect.right, courtRect.center.dy - laneH / 2),
        linePaint,
      );
      canvas.drawLine(
        Offset(courtRect.left, courtRect.center.dy + laneH / 2),
        Offset(courtRect.right, courtRect.center.dy + laneH / 2),
        linePaint,
      );
      for (int i = 1; i <= 7; i++) {
        final lx = courtRect.left + (courtRect.width * i / 8.0);
        canvas.drawLine(Offset(lx, courtRect.top), Offset(lx, courtRect.bottom), linePaint..color = const Color(0x4494A3B8));
      }
      // Wooden posts
      final postPaint = Paint()..color = const Color(0xFFF59E0B);
      canvas.drawCircle(Offset(courtRect.left + courtRect.width * 0.05, courtRect.center.dy), 5, postPaint);
      canvas.drawCircle(Offset(courtRect.right - courtRect.width * 0.05, courtRect.center.dy), 5, postPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CourtBackgroundPainter oldDelegate) => oldDelegate.sport != sport;
}
