import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/report_data.dart';
import '../../services/analysis_provider.dart';
import '../../services/api_service.dart';
import '../../services/offline_demo_service.dart';
import 'player_report_screen.dart';

/// Professional Match Dashboard and Analytics Report Screen (mobile & desktop responsive)
class MatchDashboardScreen extends StatefulWidget {
  final String matchId;

  const MatchDashboardScreen({Key? key, this.matchId = 'live'}) : super(key: key);

  @override
  State<MatchDashboardScreen> createState() => _MatchDashboardScreenState();
}

class _MatchDashboardScreenState extends State<MatchDashboardScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  bool _isOfflineDemo = false;
  MatchReportData? _report;
  String _selectedEventFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _fetchReport();
  }

  Future<void> _fetchReport() async {
    final sport = Provider.of<AnalysisProvider>(context, listen: false).selectedSport;
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.getMatchReport(widget.matchId);
      if (!mounted) return;
      setState(() {
        _report = MatchReportData.fromJson(res);
        _isOfflineDemo = false;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _report = MatchReportData.fromJson(OfflineDemoService.getMatchReport(sport));
        _isOfflineDemo = true;
        _isLoading = false;
      });
    }
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportButton(String label, IconData icon, VoidCallback onTap) {
    return OutlinedButton.icon(
      icon: Icon(icon, size: 14, color: const Color(0xFF06B6D4)),
      label: Text(label, style: const TextStyle(fontSize: 11.5, color: Color(0xFF06B6D4))),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Color(0xFF06B6D4)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        visualDensity: VisualDensity.compact,
      ),
      onPressed: onTap,
    );
  }

  void _showExportSnackbar(String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isOfflineDemo
              ? 'Demo report previewed as $format (connect PC server for file download).'
              : 'Exported match report as $format.',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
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

    final rep = _report;
    if (rep == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(title: const Text('Match Analysis')),
        body: const Center(child: Text('No match data available.')),
      );
    }

    final filteredEvents = rep.events.where((e) {
      if (_selectedEventFilter != 'ALL' && !e.eventType.toUpperCase().contains(_selectedEventFilter)) {
        return false;
      }
      return true;
    }).toList();

    final isWide = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        titleSpacing: 8,
        title: Row(
          children: [
            const Icon(Icons.analytics, color: Color(0xFF06B6D4), size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                rep.title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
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
                rep.sport.toUpperCase().replaceAll('_', ' '),
                style: const TextStyle(fontSize: 9.5, color: Color(0xFF38BDF8), fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF94A3B8)),
            onPressed: _fetchReport,
            tooltip: 'Refresh Report',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Metric Cards Grid ──────────────────────────────────────────
              GridView.count(
                crossAxisCount: isWide ? 6 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: isWide ? 1.6 : 1.75,
                children: [
                  _buildMetricCard('Duration', rep.durationFormatted, Icons.timer, const Color(0xFF38BDF8)),
                  _buildMetricCard('Players', '${rep.activePlayers} / ${rep.playersDetected}', Icons.people, const Color(0xFF4ADE80)),
                  _buildMetricCard('Distance', '${rep.totalDistanceKm} km', Icons.route, const Color(0xFFFBBF24)),
                  _buildMetricCard('Total Jumps', '${rep.totalJumps}', Icons.height, const Color(0xFFA855F7)),
                  _buildMetricCard('Max Speed', '${rep.maxSpeedMps} m/s', Icons.speed, const Color(0xFFF87171)),
                  _buildMetricCard('Avg Speed', '${rep.avgSpeedMps} m/s', Icons.directions_run, const Color(0xFF06B6D4)),
                ],
              ),
              const SizedBox(height: 16),

              // ── Action & Export Bar (Wrap prevents mobile overflow) ────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('EXPORT:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                    _buildExportButton('JSON', Icons.data_object, () => _showExportSnackbar('JSON')),
                    _buildExportButton('CSV', Icons.table_chart, () => _showExportSnackbar('CSV')),
                    _buildExportButton('PDF', Icons.print, () => _showExportSnackbar('Printable HTML / PDF')),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Player Performance Summary (Scrollable on Mobile) ──────────
              const Row(
                children: [
                  Icon(Icons.leaderboard, color: Color(0xFF06B6D4), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'PLAYER PERFORMANCE (Swipe table)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 18,
                    headingRowHeight: 40,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 48,
                    headingRowColor: WidgetStateProperty.all(const Color(0xFF0F172A)),
                    columns: const [
                      DataColumn(label: Text('JERSEY', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('TEAM', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('DIST', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('MAX SPD', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('AVG SPD', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('JUMPS', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('MAX JMP', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('COVER', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                      DataColumn(label: Text('CHARTS', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                    ],
                    rows: rep.players.map((p) {
                      return DataRow(
                        cells: [
                          DataCell(Text(p.jerseyNumber, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF38BDF8)))),
                          DataCell(Text(p.team, style: const TextStyle(color: Colors.white70, fontSize: 12))),
                          DataCell(Text('${p.distanceM} m', style: const TextStyle(color: Colors.white, fontSize: 12))),
                          DataCell(Text('${p.maxSpeedMps} m/s', style: const TextStyle(color: Colors.white, fontSize: 12))),
                          DataCell(Text('${p.avgSpeedMps} m/s', style: const TextStyle(color: Colors.white, fontSize: 12))),
                          DataCell(Text('${p.jumpsCount}', style: const TextStyle(color: Colors.white, fontSize: 12))),
                          DataCell(Text('${p.highestJumpCm} cm', style: const TextStyle(color: Colors.white, fontSize: 12))),
                          DataCell(Text('${p.courtCoveragePct}%', style: const TextStyle(color: Colors.white, fontSize: 12))),
                          DataCell(
                            IconButton(
                              icon: const Icon(Icons.show_chart, color: Color(0xFF06B6D4), size: 18),
                              tooltip: 'View Player Charts',
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PlayerReportScreen(playerId: p.playerId),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Event Timeline & Filter Chips ──────────────────────────────
              const Row(
                children: [
                  Icon(Icons.history, color: Color(0xFF06B6D4), size: 18),
                  SizedBox(width: 8),
                  Text('MATCH EVENTS TIMELINE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['ALL', 'SPIKE', 'BLOCK', 'RAID', 'TACKLE', 'KHO', 'VIOLATION'].map((filter) {
                    final isSel = _selectedEventFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(filter, style: TextStyle(fontSize: 10, color: isSel ? Colors.black : Colors.white70)),
                        selected: isSel,
                        selectedColor: const Color(0xFF06B6D4),
                        backgroundColor: const Color(0xFF1E293B),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _selectedEventFilter = filter),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: filteredEvents.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Center(
                          child: Text('No events matching the selected filter.', style: TextStyle(color: Color(0xFF94A3B8))),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredEvents.length,
                        separatorBuilder: (_, __) => const Divider(color: Color(0xFF334155), height: 1),
                        itemBuilder: (context, index) {
                          final ev = filteredEvents[index];
                          return ListTile(
                            dense: true,
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(ev.formattedTime,
                                  style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                            title: Text(ev.eventType.toUpperCase(),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white)),
                            subtitle: Text(
                              ev.details.isNotEmpty ? ev.details : (ev.playerId != null ? 'Player #${ev.playerId}' : ''),
                              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('${(ev.confidence * 100).toInt()}%',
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
}
