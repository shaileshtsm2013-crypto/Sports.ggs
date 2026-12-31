import 'package:flutter/material.dart';

/// Top bar displaying live performance metrics and status (mobile-scrollable, zero overflow)
class StatsBar extends StatelessWidget {
  final double fps;
  final int frameCount;
  final int playerCount;
  final String sport;
  final bool isRunning;
  final bool isDemoMode;

  const StatsBar({
    Key? key,
    required this.fps,
    required this.frameCount,
    required this.playerCount,
    required this.sport,
    required this.isRunning,
    this.isDemoMode = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: const Color(0xFF1E293B),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Live status pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: !isRunning
                    ? Colors.grey[700]
                    : isDemoMode
                        ? const Color(0xFF0284C7)
                        : const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isRunning ? Icons.fiber_manual_record : Icons.pause,
                    size: 9,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    !isRunning
                        ? 'STANDBY'
                        : isDemoMode
                            ? 'ON-DEVICE'
                            : 'LIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _buildMetric('FPS', fps.toStringAsFixed(1), const Color(0xFF06B6D4)),
            const SizedBox(width: 12),
            _buildMetric('FRAMES', frameCount.toString(), Colors.white70),
            const SizedBox(width: 12),
            _buildMetric('PLAYERS', playerCount.toString(), const Color(0xFFF59E0B)),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF334155),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                sport.toUpperCase().replaceAll('_', ' '),
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, String value, Color valueColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.bold),
        ),
        Text(
          value,
          style: TextStyle(color: valueColor, fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
