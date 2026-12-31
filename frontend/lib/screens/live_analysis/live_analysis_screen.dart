import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/analysis_provider.dart';
import '../../widgets/camera_view.dart';
import '../../widgets/stats_bar.dart';
import '../../widgets/ai_chat_panel.dart';
import '../../widgets/confidence_badge.dart';
import '../reports/match_dashboard_screen.dart';
import '../replay/video_replay_screen.dart';

/// Responsive Live Analysis screen supporting phone portrait, landscape, and desktop ratios.
class LiveAnalysisScreen extends StatefulWidget {
  const LiveAnalysisScreen({Key? key}) : super(key: key);

  @override
  State<LiveAnalysisScreen> createState() => _LiveAnalysisScreenState();
}

class _LiveAnalysisScreenState extends State<LiveAnalysisScreen> {
  bool? _showChatOverride;
  bool _showSkeleton = true;
  bool _showBoxes = true;
  bool _showTrails = true;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AnalysisProvider>(context);
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW >= 800;
    final showChat = _showChatOverride ?? isWide;

    final sportTitle = provider.selectedSport.toUpperCase().replaceAll('_', ' ');

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: Text(
          isWide ? '$sportTitle Live Analysis' : sportTitle,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: isWide
            ? _buildDesktopActions(provider, showChat)
            : _buildMobileActions(provider, showChat),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top telemetry bar (scrollable horizontally on phones)
            StatsBar(
              fps: provider.fps,
              frameCount: provider.frameCount,
              playerCount: provider.activePlayers.length,
              sport: provider.selectedSport,
              isRunning: provider.isRunning,
              isDemoMode: provider.isDemoMode,
            ),
            // Sport match status banners (scrollable horizontally on phones)
            if (provider.selectedSport == 'volleyball') _buildVolleyballRallyBar(provider),
            if (provider.selectedSport == 'kabaddi') _buildKabaddiRaidBar(provider),
            if (provider.selectedSport == 'kho_kho') _buildKhoKhoStatusBar(provider),

            // Main layout adapts automatically to mobile portrait vs wide tablet/desktop
            Expanded(
              child: isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: _buildVideoAndTelemetry(provider, isWide: true),
                        ),
                        if (showChat) const AIChatPanel(width: 340),
                      ],
                    )
                  : Column(
                      children: [
                        // Keep crisp 16:9 court viewport on phone screens
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: _buildVideoViewport(provider, compact: true),
                        ),
                        // Active Violations Ticker
                        if (provider.activeViolations.isNotEmpty) _buildViolationTicker(provider),
                        // Toggleable lower area: either AI Chat or live players & controls
                        Expanded(
                          child: showChat
                              ? const AIChatPanel(width: null)
                              : _buildMobileBottomPanel(provider),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMobileActions(AnalysisProvider provider, bool showChat) {
    return [
      IconButton(
        icon: Icon(
          showChat ? Icons.chat_bubble : Icons.chat_bubble_outline,
          color: showChat ? const Color(0xFF06B6D4) : Colors.white,
        ),
        tooltip: showChat ? 'Show Players & Controls' : 'Open AI Assistant',
        onPressed: () => setState(() => _showChatOverride = !showChat),
      ),
      IconButton(
        icon: const Icon(Icons.analytics, color: Color(0xFF06B6D4)),
        tooltip: 'Match Dashboard',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MatchDashboardScreen()),
        ),
      ),
      PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert),
        tooltip: 'Overlays & Tools',
        color: const Color(0xFF1E293B),
        onSelected: (val) {
          switch (val) {
            case 'skeleton':
              setState(() => _showSkeleton = !_showSkeleton);
              break;
            case 'boxes':
              setState(() => _showBoxes = !_showBoxes);
              break;
            case 'trails':
              setState(() => _showTrails = !_showTrails);
              break;
            case 'reset':
              if (provider.selectedSport == 'volleyball') {
                provider.resetRally();
              } else if (provider.selectedSport == 'kabaddi') {
                provider.resetRaid();
              } else {
                provider.resetKhoKhoTurn();
              }
              break;
            case 'replay':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const VideoReplayScreen()),
              );
              break;
          }
        },
        itemBuilder: (_) => [
          CheckedPopupMenuItem(
            value: 'skeleton',
            checked: _showSkeleton,
            child: const Text('Pose Skeletons'),
          ),
          CheckedPopupMenuItem(
            value: 'boxes',
            checked: _showBoxes,
            child: const Text('Bounding Boxes'),
          ),
          CheckedPopupMenuItem(
            value: 'trails',
            checked: _showTrails,
            child: const Text('Motion Trails'),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'reset',
            child: Row(
              children: [
                Icon(Icons.refresh, size: 18, color: Color(0xFFF59E0B)),
                SizedBox(width: 8),
                Text('Reset Round'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'replay',
            child: Row(
              children: [
                Icon(Icons.replay, size: 18, color: Color(0xFFA855F7)),
                SizedBox(width: 8),
                Text('Video Replay'),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildDesktopActions(AnalysisProvider provider, bool showChat) {
    return [
      IconButton(
        icon: Icon(_showSkeleton ? Icons.accessibility_new : Icons.accessibility,
            color: _showSkeleton ? const Color(0xFF06B6D4) : Colors.grey),
        tooltip: 'Toggle Skeletons',
        onPressed: () => setState(() => _showSkeleton = !_showSkeleton),
      ),
      IconButton(
        icon: Icon(_showBoxes ? Icons.crop_free : Icons.check_box_outline_blank,
            color: _showBoxes ? const Color(0xFF10B981) : Colors.grey),
        tooltip: 'Toggle Bounding Boxes',
        onPressed: () => setState(() => _showBoxes = !_showBoxes),
      ),
      IconButton(
        icon: Icon(_showTrails ? Icons.timeline : Icons.show_chart,
            color: _showTrails ? const Color(0xFFFF007F) : Colors.grey),
        tooltip: 'Toggle Motion Trails',
        onPressed: () => setState(() => _showTrails = !_showTrails),
      ),
      IconButton(
        icon: const Icon(Icons.refresh, color: Color(0xFFF59E0B)),
        tooltip: 'Reset Round',
        onPressed: () {
          if (provider.selectedSport == 'volleyball') {
            provider.resetRally();
          } else if (provider.selectedSport == 'kabaddi') {
            provider.resetRaid();
          } else {
            provider.resetKhoKhoTurn();
          }
        },
      ),
      const VerticalDivider(width: 20, indent: 12, endIndent: 12),
      IconButton(
        icon: const Icon(Icons.analytics, color: Color(0xFF06B6D4)),
        tooltip: 'Match Dashboard & Reports',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MatchDashboardScreen()),
        ),
      ),
      IconButton(
        icon: const Icon(Icons.replay, color: Color(0xFFA855F7)),
        tooltip: 'Video Replay & Scrubber',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const VideoReplayScreen()),
        ),
      ),
      IconButton(
        icon: Icon(showChat ? Icons.chat_bubble : Icons.chat_bubble_outline),
        tooltip: 'Toggle AI Assistant',
        onPressed: () => setState(() => _showChatOverride = !showChat),
      ),
    ];
  }

  Widget _buildVideoViewport(AnalysisProvider provider, {required bool compact}) {
    return Stack(
      children: [
        CameraView(
          isRunning: provider.isRunning,
          isDemoMode: provider.isDemoMode,
          sport: provider.selectedSport,
          players: provider.activePlayers,
          showSkeleton: _showSkeleton,
          showBoxes: _showBoxes,
          showTrails: _showTrails,
        ),
        // Floating compact feed controls
        Positioned(
          bottom: compact ? 8 : 16,
          left: 12,
          right: 12,
          child: Center(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 16,
                vertical: compact ? 4 : 8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withOpacity(0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      if (provider.isRunning) {
                        provider.stopAnalysis();
                      } else {
                        provider.startAnalysis();
                      }
                    },
                    icon: Icon(provider.isRunning ? Icons.stop : Icons.play_arrow, size: 18),
                    label: Text(
                      provider.isRunning ? 'Stop' : 'Start Feed',
                      style: TextStyle(fontSize: compact ? 12 : 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: provider.isRunning
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 12 : 18,
                        vertical: compact ? 6 : 10,
                      ),
                      visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(
                      provider.isPaused ? Icons.play_circle : Icons.pause_circle,
                      color: provider.isRunning ? Colors.white : Colors.white38,
                    ),
                    tooltip: provider.isPaused ? 'Resume' : 'Pause',
                    visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
                    onPressed: provider.isRunning ? () => provider.togglePause() : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVideoAndTelemetry(AnalysisProvider provider, {required bool isWide}) {
    return Column(
      children: [
        Expanded(child: _buildVideoViewport(provider, compact: false)),
        if (provider.activeViolations.isNotEmpty) _buildViolationTicker(provider),
        if (provider.activePlayers.isNotEmpty)
          Container(
            height: 86,
            color: const Color(0xFF1E293B),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: provider.activePlayers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _buildPlayerCard(provider.activePlayers[index]),
            ),
          ),
      ],
    );
  }

  Widget _buildMobileBottomPanel(AnalysisProvider provider) {
    return Column(
      children: [
        // Compact overlay quick toggles
        Container(
          color: const Color(0xFF0F172A),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Skeleton', style: TextStyle(fontSize: 11)),
                  selected: _showSkeleton,
                  onSelected: (v) => setState(() => _showSkeleton = v),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text('Boxes', style: TextStyle(fontSize: 11)),
                  selected: _showBoxes,
                  onSelected: (v) => setState(() => _showBoxes = v),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 6),
                FilterChip(
                  label: const Text('Trails', style: TextStyle(fontSize: 11)),
                  selected: _showTrails,
                  onSelected: (v) => setState(() => _showTrails = v),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF06B6D4)),
                  label: const Text('AI Rules', style: TextStyle(fontSize: 11)),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _showChatOverride = true),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: Color(0xFF334155)),
        Expanded(
          child: provider.activePlayers.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_run, size: 40, color: Colors.white24),
                        const SizedBox(height: 10),
                        const Text(
                          'No active players tracked yet',
                          style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          provider.isBackendOnline
                              ? 'Tap Start Feed to stream live analysis from your backend.'
                              : 'Tap Start Feed to launch live on-device simulation right away.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: provider.activePlayers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _buildPlayerCard(provider.activePlayers[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(dynamic p) {
    final kin = p.kinematics;
    final isAirborne = kin.movementState == 'airborne';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isAirborne ? const Color(0xFF4C1D95) : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isAirborne ? const Color(0xFFA855F7) : const Color(0xFF334155),
          width: isAirborne ? 1.8 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'ID #${p.playerId}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              ConfidenceBadge(confidence: p.confidence),
              if (p.team != 'unknown' && p.team.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: (p.team == 'Team A'
                            ? const Color(0xFF2563EB)
                            : const Color(0xFFD97706))
                        .withOpacity(0.25),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: p.team == 'Team A'
                          ? const Color(0xFF60A5FA)
                          : const Color(0xFFFBBF24),
                    ),
                  ),
                  child: Text(
                    '${p.team == 'Team A' ? 'T-A' : 'T-B'}${p.courtZone.isNotEmpty ? ' ${p.courtZone.replaceAll("Zone ", "Z")}' : ''}',
                    style: TextStyle(
                      color: p.team == 'Team A'
                          ? const Color(0xFF93C5FD)
                          : const Color(0xFFFDE68A),
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getStateColor(kin.movementState).withOpacity(0.25),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  kin.movementState.toUpperCase(),
                  style: TextStyle(
                    color: _getStateColor(kin.movementState),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              Text(
                'Speed: ${kin.instantSpeedMps.toStringAsFixed(1)} m/s',
                style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 11, fontWeight: FontWeight.bold),
              ),
              Text(
                'Max: ${kin.maxSpeedMps.toStringAsFixed(1)}',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
              ),
              Text(
                'Dist: ${kin.totalDistanceM.toStringAsFixed(1)}m',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              if (kin.jumpsCount > 0)
                Text(
                  'Jumps: ${kin.jumpsCount} (${kin.highestJumpCm.toStringAsFixed(0)}cm)',
                  style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 11, fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViolationTicker(AnalysisProvider provider) {
    final v = provider.activeViolations.first;
    return Container(
      width: double.infinity,
      color: const Color(0xFF7F1D1D),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFFCA5A5), size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'FOUL: ${v.violationType} | #${v.playerId} (${v.team}) — ${v.description}',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.red.shade900,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.red.shade400),
            ),
            child: Text(
              '${v.confidenceLevel}',
              style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStateColor(String state) {
    switch (state) {
      case 'airborne':
        return const Color(0xFFA855F7);
      case 'sprinting':
        return const Color(0xFFEF4444);
      case 'running':
        return const Color(0xFFF59E0B);
      case 'walking':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  Widget _buildVolleyballRallyBar(AnalysisProvider provider) {
    final state = provider.rallyState.toUpperCase();
    final stateColor = _getRallyStateColor(state);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildStatePill(state, stateColor),
            const SizedBox(width: 10),
            if (provider.volleyball?.servingTeam != null) ...[
              Text('Server: ${provider.volleyball!.servingTeam}',
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
              const SizedBox(width: 10),
            ],
            if (provider.volleyball != null && provider.volleyball!.rallyDurationSeconds > 0) ...[
              Text('${provider.volleyball!.rallyDurationSeconds.toStringAsFixed(1)}s',
                  style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
            ],
            if (provider.volleyball != null && provider.volleyball!.contactsCount > 0) ...[
              Text('Hits: ${provider.volleyball!.contactsCount}',
                  style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
            ],
            ...provider.recentEvents.take(4).map((e) {
              final color = e.eventType == 'SPIKE' ? const Color(0xFFEF4444) : const Color(0xFF06B6D4);
              return _buildEventBadge('${e.eventType} #${e.playerId}', color);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildKabaddiRaidBar(AnalysisProvider provider) {
    final kabaddi = provider.kabaddi;
    final state = kabaddi?.raidState ?? 'WAITING';
    final stateColor = state == 'RAID_ACTIVE'
        ? const Color(0xFF10B981)
        : state == 'RAID_COMPLETE'
            ? const Color(0xFF3B82F6)
            : const Color(0xFF64748B);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildStatePill(state, stateColor),
            const SizedBox(width: 10),
            if (kabaddi?.activeRaiderId != null) ...[
              Text('Raider: #${kabaddi!.activeRaiderId} (${kabaddi.raidingTeam ?? ""})',
                  style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
            ],
            if (kabaddi != null && kabaddi.raidPoints > 0) ...[
              Text('Pts: ${kabaddi.raidPoints}',
                  style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
            ],
            if (kabaddi?.doOrDieActive == true) ...[
              _buildEventBadge('DO OR DIE!', const Color(0xFFEF4444)),
            ],
            if (kabaddi != null && kabaddi.consecutiveEmptyRaids.isNotEmpty) ...[
              Text('Empty: A:${kabaddi.consecutiveEmptyRaids["Team A"] ?? 0} B:${kabaddi.consecutiveEmptyRaids["Team B"] ?? 0}',
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
              const SizedBox(width: 10),
            ],
            if (kabaddi != null)
              ...kabaddi.events.reversed.take(4).map((e) {
                final color = e.eventType.contains('TACKLE') ? const Color(0xFFEF4444) : const Color(0xFF10B981);
                return _buildEventBadge(e.eventType, color);
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildKhoKhoStatusBar(AnalysisProvider provider) {
    final khoKho = provider.khoKho;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildStatePill(
              khoKho?.activeChaserId != null ? 'CHASER #${khoKho!.activeChaserId}' : 'NO ACTIVE CHASER',
              const Color(0xFF06B6D4),
            ),
            const SizedBox(width: 10),
            if (khoKho?.committedDirection != null) ...[
              Text('Dir: ${khoKho!.committedDirection!.toUpperCase()}',
                  style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
            ],
            Text('Runners: ${khoKho?.runnersRemaining ?? 3}/${khoKho?.runnersInBatch ?? 3}',
                style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 11, fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            if (khoKho != null)
              ...khoKho.events.reversed.take(4).map((e) {
                final color = e.eventType == 'RUNNER_TAGGED' ? const Color(0xFFEF4444) : const Color(0xFF10B981);
                return _buildEventBadge(e.eventType, color);
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildStatePill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildEventBadge(String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.bold),
      ),
    );
  }

  Color _getRallyStateColor(String state) {
    switch (state) {
      case 'RALLY_ACTIVE':
        return const Color(0xFF10B981);
      case 'SERVE':
        return const Color(0xFFF59E0B);
      case 'POINT_SCORED':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF64748B);
    }
  }
}
