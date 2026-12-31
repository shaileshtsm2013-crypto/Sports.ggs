import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/analysis_provider.dart';
import '../sport_selection/sport_selection_screen.dart';
import '../live_analysis/live_analysis_screen.dart';
import '../settings/settings_screen.dart';
import '../calibration/calibration_screen.dart';
import '../heatmap/heatmap_screen.dart';
import '../reports/match_dashboard_screen.dart';
import '../replay/video_replay_screen.dart';

/// Main navigation and dashboard landing screen (responsive for phones & desktops)
class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AnalysisProvider>(context);
    final isWide = MediaQuery.of(context).size.width >= 600;
    final horizontalPad = isWide ? 24.0 : 14.0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sports, color: Color(0xFF06B6D4), size: 22),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Sports Analyzer AI',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Settings & Server',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Connection / On-Device Mode status pill (tappable to configure server)
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: provider.isBackendOnline
                          ? const Color(0xFF10B981).withOpacity(0.6)
                          : const Color(0xFF06B6D4).withOpacity(0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        provider.isBackendOnline ? Icons.wifi : Icons.offline_bolt,
                        size: 16,
                        color: provider.isBackendOnline
                            ? const Color(0xFF10B981)
                            : const Color(0xFF06B6D4),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          provider.isBackendOnline
                              ? 'Connected to PC Backend (${provider.serverOrigin})'
                              : 'On-Device Mode — Works without internet. Tap to connect PC server.',
                          style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.settings, size: 15, color: Color(0xFF94A3B8)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Hero banner card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(isWide ? 24 : 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F766E), Color(0xFF0369A1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI-Powered Sports Vision',
                      style: TextStyle(
                        fontSize: isWide ? 24 : 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Real-time player tracking, movement paths, 17-keypoint pose estimation, and court homography.',
                      style: TextStyle(color: Colors.white70, fontSize: isWide ? 14 : 12.5),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: isWide ? null : double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LiveAnalysisScreen()),
                          );
                        },
                        icon: const Icon(Icons.play_circle_fill, size: 20),
                        label: const Text('Open Live Analysis Feed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F172A),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Quick Tools Grid (2 columns compact on mobile, wider cards on tablet/desktop)
              const Text(
                'Tactical & Analytics Tools',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wideCard = constraints.maxWidth >= 540;
                  final crossCount = 2;
                  final spacing = 10.0;
                  final cardWidth = (constraints.maxWidth - spacing) / crossCount;
                  final aspect = wideCard ? 2.8 : (cardWidth / 108.0).clamp(1.25, 1.85);

                  return GridView.count(
                    crossAxisCount: crossCount,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    childAspectRatio: aspect,
                    children: [
                      _buildToolCard(
                        context: context,
                        title: 'Court Calibration',
                        subtitle: '4-point homography',
                        icon: Icons.straighten,
                        color: const Color(0xFF10B981),
                        horizontal: wideCard,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CalibrationScreen()),
                        ),
                      ),
                      _buildToolCard(
                        context: context,
                        title: 'Heatmaps',
                        subtitle: '2D coverage density',
                        icon: Icons.whatshot,
                        color: const Color(0xFFF59E0B),
                        horizontal: wideCard,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const HeatmapScreen()),
                        ),
                      ),
                      _buildToolCard(
                        context: context,
                        title: 'Match Dashboard',
                        subtitle: 'Reports & charts',
                        icon: Icons.analytics,
                        color: const Color(0xFF06B6D4),
                        horizontal: wideCard,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const MatchDashboardScreen()),
                        ),
                      ),
                      _buildToolCard(
                        context: context,
                        title: 'Video Replay',
                        subtitle: 'Scrubber & markers',
                        icon: Icons.replay,
                        color: const Color(0xFFA855F7),
                        horizontal: wideCard,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const VideoReplayScreen()),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // Current Sport selection card
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Active Sport Discipline',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SportSelectionScreen()),
                    ),
                    child: const Text('Change Sport'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SportSelectionScreen()),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Card(
                  color: const Color(0xFF1E293B),
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFF334155)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF06B6D4).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _getSportIcon(provider.selectedSport),
                            color: const Color(0xFF06B6D4),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                provider.selectedSport.toUpperCase().replaceAll('_', ' '),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'YOLOv8 + Kalman Tracker + 17-Keypoint Pose',
                                style: TextStyle(color: Colors.grey[400], fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 15, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool horizontal,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: horizontal
            ? Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(subtitle,
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(height: 8),
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 10.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
      ),
    );
  }

  IconData _getSportIcon(String sport) {
    switch (sport) {
      case 'volleyball':
        return Icons.sports_volleyball;
      case 'kabaddi':
        return Icons.sports_kabaddi;
      case 'kho_kho':
        return Icons.directions_run;
      default:
        return Icons.sports;
    }
  }
}
