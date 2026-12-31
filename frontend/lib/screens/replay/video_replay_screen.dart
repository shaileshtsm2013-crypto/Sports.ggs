import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/report_data.dart';
import '../../services/analysis_provider.dart';
import '../../services/api_service.dart';
import '../../services/offline_demo_service.dart';

/// Video Replay Controller with 16:9 viewport, scrubber & interactive event markers (mobile-responsive)
class VideoReplayScreen extends StatefulWidget {
  final String matchId;

  const VideoReplayScreen({Key? key, this.matchId = 'live'}) : super(key: key);

  @override
  State<VideoReplayScreen> createState() => _VideoReplayScreenState();
}

class _VideoReplayScreenState extends State<VideoReplayScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  bool _isPlaying = false;
  double _currentTime = 0.0;
  double _totalDuration = 300.0;
  Timer? _playbackTimer;
  List<ReplayMarker> _markers = [];
  ReplayMarker? _selectedMarker;

  @override
  void initState() {
    super.initState();
    _fetchReplayData();
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchReplayData() async {
    final sport = Provider.of<AnalysisProvider>(context, listen: false).selectedSport;
    setState(() => _isLoading = true);
    try {
      final rep = await _apiService.getMatchReport(widget.matchId);
      final rawMarkers = await _apiService.getReplayTimeline(widget.matchId);

      final dur = (rep['duration_sec'] as num?)?.toDouble() ?? 300.0;
      final parsedMarkers = rawMarkers
          .map((m) => ReplayMarker.fromJson(Map<String, dynamic>.from(m)))
          .toList();

      if (!mounted) return;
      setState(() {
        _totalDuration = dur > 10.0 ? dur : 300.0;
        _markers = parsedMarkers;
        _isLoading = false;
      });
    } catch (_) {
      final demo = OfflineDemoService.getMatchReport(sport);
      final demoMarkers = (demo['timeline_markers'] as List)
          .map((m) => ReplayMarker.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      if (!mounted) return;
      setState(() {
        _totalDuration = (demo['duration_sec'] as num?)?.toDouble() ?? 300.0;
        _markers = demoMarkers;
        _isLoading = false;
      });
    }
  }

  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _playbackTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }
          setState(() {
            if (_currentTime >= _totalDuration) {
              _currentTime = 0.0;
              _isPlaying = false;
              timer.cancel();
            } else {
              _currentTime += 0.1;
            }
          });
        });
      } else {
        _playbackTimer?.cancel();
      }
    });
  }

  void _seekRelative(double seconds) {
    setState(() {
      _currentTime = (_currentTime + seconds).clamp(0.0, _totalDuration);
    });
  }

  void _seekTo(double timestamp) {
    setState(() {
      _currentTime = timestamp.clamp(0.0, _totalDuration);
    });
  }

  String _formatTime(double sec) {
    final s = sec.toInt();
    final m = s ~/ 60;
    final remSec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${remSec.toString().padLeft(2, '0')}';
  }

  Color _getMarkerColor(String type) {
    final t = type.toLowerCase();
    if (t.contains('spike') || t.contains('tackle')) return const Color(0xFFF87171);
    if (t.contains('jump')) return const Color(0xFF06B6D4);
    if (t.contains('rally') || t.contains('raid')) return const Color(0xFF4ADE80);
    if (t.contains('violation') || t.contains('fault')) return const Color(0xFFFBBF24);
    if (t.contains('kho')) return const Color(0xFFA855F7);
    return const Color(0xFF38BDF8);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        titleSpacing: 8,
        title: const Row(
          children: [
            Icon(Icons.replay, color: Color(0xFF06B6D4), size: 20),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Video Replay & Scrubber',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 16:9 Video Viewport ────────────────────────────────────────
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isPlaying ? Icons.sports_volleyball : Icons.pause_circle_outline,
                              size: 48,
                              color: const Color(0xFF06B6D4).withOpacity(0.55),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Replay: ${_formatTime(_currentTime)} / ${_formatTime(_totalDuration)}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _selectedMarker != null
                                  ? '${_selectedMarker!.eventType.toUpperCase()}: ${_selectedMarker!.description}'
                                  : 'Playback synchronized with kinematics',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFF06B6D4)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.fiber_smart_record, color: Colors.red, size: 11),
                              SizedBox(width: 5),
                              Text('SYNC REPLAY',
                                  style: TextStyle(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // ── Timeline Scrubber with Event Dots ──────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(_formatTime(_currentTime),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF38BDF8))),
                        const Spacer(),
                        Text(_formatTime(_totalDuration),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: const Color(0xFF06B6D4),
                            inactiveTrackColor: const Color(0xFF334155),
                            thumbColor: Colors.white,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                            trackHeight: 4,
                          ),
                          child: Slider(
                            value: _currentTime.clamp(0.0, _totalDuration),
                            min: 0.0,
                            max: _totalDuration,
                            onChanged: _seekTo,
                          ),
                        ),
                        IgnorePointer(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final w = (constraints.maxWidth - 32).clamp(1.0, double.infinity);
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 16),
                                height: 14,
                                child: Stack(
                                  children: _markers.map((m) {
                                    final frac = (m.timestamp / _totalDuration).clamp(0.0, 1.0);
                                    return Positioned(
                                      left: w * frac - 4,
                                      top: 3,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: _getMarkerColor(m.eventType),
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 1),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.replay_5, size: 16),
                          label: const Text('5s', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F172A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          onPressed: () => _seekRelative(-5.0),
                        ),
                        const SizedBox(width: 14),
                        IconButton(
                          iconSize: 42,
                          icon: Icon(
                            _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                            color: const Color(0xFF06B6D4),
                          ),
                          onPressed: _togglePlayPause,
                        ),
                        const SizedBox(width: 14),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.forward_5, size: 16),
                          label: const Text('5s', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F172A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          onPressed: () => _seekRelative(5.0),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Clickable Event Markers List ───────────────────────────────
              const Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.touch_app, color: Color(0xFF06B6D4), size: 16),
                      SizedBox(width: 6),
                      Text('EVENT JUMP LIST', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                  Text('Tap any event to seek', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: _markers.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Center(
                          child: Text('No replay event markers detected.', style: TextStyle(color: Color(0xFF94A3B8))),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _markers.length,
                        separatorBuilder: (_, __) => const Divider(color: Color(0xFF334155), height: 1),
                        itemBuilder: (context, index) {
                          final m = _markers[index];
                          final isNear = (_currentTime - m.timestamp).abs() < 1.5;
                          return ListTile(
                            dense: true,
                            tileColor: isNear ? const Color(0xFF06B6D4).withOpacity(0.12) : null,
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getMarkerColor(m.eventType).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: _getMarkerColor(m.eventType)),
                              ),
                              child: Text(
                                m.eventType.toUpperCase(),
                                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: _getMarkerColor(m.eventType)),
                              ),
                            ),
                            title: Text(m.description,
                                style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(m.formattedTime,
                                    style: const TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_ios, size: 10, color: Color(0xFF64748B)),
                              ],
                            ),
                            onTap: () {
                              _seekTo(m.timestamp);
                              setState(() => _selectedMarker = m);
                            },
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
}
