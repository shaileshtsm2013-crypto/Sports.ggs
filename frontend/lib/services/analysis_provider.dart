import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/detection_frame.dart';
import '../models/player.dart';
import '../models/volleyball_data.dart';
import '../models/kabaddi_data.dart';
import '../models/kho_kho_data.dart';
import 'api_service.dart';
import 'offline_demo_service.dart';
import 'websocket_service.dart';

/// Central state provider for real-time sports analysis.
/// Automatically uses the live FastAPI backend when reachable, and seamlessly
/// falls back to the built-in On-Device Engine so mobile users never hit
/// "No internet" dead ends.
class AnalysisProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final WebSocketService _wsService = WebSocketService();

  String _selectedSport = 'volleyball';
  String _selectedSource = 'synthetic';
  bool _isRunning = false;
  bool _isPaused = false;
  bool _isBackendOnline = false;
  bool _isDemoMode = false;
  bool _isCheckingServer = false;
  double _fps = 0.0;
  int _frameCount = 0;

  DetectionFrame? _latestFrame;
  List<PlayerTrack> _activePlayers = [];
  VolleyballTelemetry? _volleyball;
  KabaddiTelemetry? _kabaddi;
  KhoKhoTelemetry? _khoKho;
  String _rallyState = 'IDLE';
  List<VolleyballViolation> _activeViolations = [];
  List<VolleyballEvent> _recentEvents = [];

  final List<Map<String, String>> _chatMessages = [
    {
      'role': 'assistant',
      'content':
          'Welcome to Sports Analyzer AI! Ask me about Volleyball, Kabaddi, or Kho Kho rules, fouls, court lines, and tactics — works 100% offline on your phone.'
    }
  ];
  bool _isChatLoading = false;
  String _aiProvider = 'offline'; // 'gemini' or 'offline'

  StreamSubscription? _wsSubscription;
  Timer? _demoTimer;
  int _demoFrameIdx = 0;

  AnalysisProvider() {
    // Silent initial probe so UI immediately displays live vs on-device status.
    checkBackendConnection();
  }

  // Getters
  String get selectedSport => _selectedSport;
  String get selectedSource => _selectedSource;
  bool get isRunning => _isRunning;
  bool get isPaused => _isPaused;
  bool get isBackendOnline => _isBackendOnline;
  bool get isDemoMode => _isDemoMode;
  bool get isCheckingServer => _isCheckingServer;
  String get serverOrigin => AppConstants.serverOrigin;
  double get fps => _fps;
  int get frameCount => _frameCount;
  DetectionFrame? get latestFrame => _latestFrame;
  List<PlayerTrack> get activePlayers => _activePlayers;
  VolleyballTelemetry? get volleyball => _volleyball;
  KabaddiTelemetry? get kabaddi => _kabaddi;
  KhoKhoTelemetry? get khoKho => _khoKho;
  String get rallyState => _rallyState;
  List<VolleyballViolation> get activeViolations => _activeViolations;
  List<VolleyballEvent> get recentEvents => _recentEvents;
  List<Map<String, String>> get chatMessages => _chatMessages;
  bool get isChatLoading => _isChatLoading;
  String get aiProvider => _aiProvider;

  void setSport(String sport) {
    _selectedSport = sport;
    _volleyball = null;
    _kabaddi = null;
    _khoKho = null;
    _activeViolations = [];
    _recentEvents = [];
    _rallyState = 'IDLE';
    notifyListeners();
  }

  void setSource(String source) {
    _selectedSource = source;
    notifyListeners();
  }

  /// Checks whether the configured PC/cloud backend server is reachable.
  Future<bool> checkBackendConnection({String? newOrigin}) async {
    if (newOrigin != null && newOrigin.trim().isNotEmpty) {
      AppConstants.setServerOrigin(newOrigin);
    }
    _isCheckingServer = true;
    notifyListeners();

    final ok = await _apiService.client.pingRoot(
      customTimeout: const Duration(milliseconds: 2200),
    );
    _isBackendOnline = ok;
    _isCheckingServer = false;
    notifyListeners();
    return ok;
  }

  void _applyFrame(DetectionFrame frame) {
    _latestFrame = frame;
    _fps = frame.fps;
    _frameCount = frame.frameIndex;
    _activePlayers = frame.players;
    if (frame.volleyball != null) {
      _volleyball = frame.volleyball;
      _rallyState = frame.volleyball!.rallyState;
      _activeViolations = frame.volleyball!.activeViolations;
      _recentEvents = frame.volleyball!.recentEvents;
    }
    if (frame.kabaddi != null) {
      _kabaddi = frame.kabaddi;
    }
    if (frame.khoKho != null) {
      _khoKho = frame.khoKho;
    }
  }

  void _startDemoLoop() {
    _demoTimer?.cancel();
    _isDemoMode = true;
    _isRunning = true;
    _isPaused = false;
    _applyFrame(OfflineDemoService.generateFrame(
      sport: _selectedSport,
      frameIndex: _demoFrameIdx++,
    ));
    notifyListeners();

    _demoTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!_isRunning || _isPaused) return;
      _applyFrame(OfflineDemoService.generateFrame(
        sport: _selectedSport,
        frameIndex: _demoFrameIdx++,
      ));
      notifyListeners();
    });
  }

  Future<void> startAnalysis() async {
    _demoTimer?.cancel();
    _wsSubscription?.cancel();

    try {
      await _apiService.startCamera(
        source: _selectedSource,
        sport: _selectedSport,
      );
      _isBackendOnline = true;
      _isDemoMode = false;
      _isRunning = true;
      _isPaused = false;

      _wsService.connect();
      _wsSubscription = _wsService.frameStream.listen((frame) {
        _applyFrame(frame);
        notifyListeners();
      });

      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Backend unavailable, switching to On-Device mode: $e');
      _isBackendOnline = false;
      _startDemoLoop();
    }
  }

  Future<void> stopAnalysis() async {
    _demoTimer?.cancel();
    _wsService.disconnect();
    _wsSubscription?.cancel();

    if (_isBackendOnline && !_isDemoMode) {
      try {
        await _apiService.stopCamera();
      } catch (_) {}
    }

    _isRunning = false;
    _isPaused = false;
    _isDemoMode = false;
    _fps = 0.0;
    _activePlayers = [];
    _latestFrame = null;
    _volleyball = null;
    _kabaddi = null;
    _khoKho = null;
    _rallyState = 'IDLE';
    _activeViolations = [];
    _recentEvents = [];
    notifyListeners();
  }

  Future<void> resetRally() async {
    if (_isBackendOnline && !_isDemoMode) {
      try {
        await _apiService.resetRally();
      } catch (_) {}
    }
    _rallyState = 'IDLE';
    _activeViolations = [];
    _demoFrameIdx = 0;
    notifyListeners();
  }

  Future<void> resetRaid() async {
    if (_isBackendOnline && !_isDemoMode) {
      try {
        await _apiService.resetRaid();
      } catch (_) {}
    }
    _demoFrameIdx = 0;
    notifyListeners();
  }

  Future<void> resetKhoKhoTurn() async {
    if (_isBackendOnline && !_isDemoMode) {
      try {
        await _apiService.resetKhoKhoTurn();
      } catch (_) {}
    }
    _demoFrameIdx = 0;
    notifyListeners();
  }

  Future<void> togglePause() async {
    if (_isDemoMode) {
      _isPaused = !_isPaused;
      notifyListeners();
      return;
    }
    try {
      if (_isPaused) {
        await _apiService.resumeCamera();
        _isPaused = false;
      } else {
        await _apiService.pauseCamera();
        _isPaused = true;
      }
      notifyListeners();
    } catch (_) {
      _isPaused = !_isPaused;
      notifyListeners();
    }
  }

  /// Builds a compact live-game context string to inject into the chat system prompt.
  String _buildLiveContext() {
    final parts = <String>[];
    parts.add('Sport: $_selectedSport');
    if (_isRunning) {
      parts.add(
          'Mode: ${_isDemoMode ? "On-Device Demo" : "Live Backend"} (${_fps.toStringAsFixed(1)} fps, frame $_frameCount)');
    }
    if (_volleyball != null) {
      parts.add('Rally state: $_rallyState');
      if (_activeViolations.isNotEmpty) {
        parts.add('Active violations: ${_activeViolations.map((v) => v.violationType).join(', ')}');
      }
      if (_recentEvents.isNotEmpty) {
        parts.add('Recent events: ${_recentEvents.take(3).map((e) => e.eventType).join(', ')}');
      }
    }
    if (_kabaddi != null) {
      parts.add('Kabaddi raid state: ${_kabaddi!.raidState}');
      parts.add('Raid points: ${_kabaddi!.raidPoints}, Do-or-Die: ${_kabaddi!.doOrDieActive}');
    }
    if (_khoKho != null) {
      parts.add(
          'Kho Kho active chaser: ${_khoKho!.activeChaserId}, runners remaining: ${_khoKho!.runnersRemaining}');
    }
    return parts.join(' | ');
  }

  Future<void> sendChatMessage(String message) async {
    if (message.trim().isEmpty) return;

    _chatMessages.add({'role': 'user', 'content': message});
    _isChatLoading = true;
    notifyListeners();

    final liveCtx = _buildLiveContext();

    try {
      final res = await _apiService.sendChatMessage(
        messages: _chatMessages,
        sport: _selectedSport,
        liveContext: liveCtx,
      );
      final reply = res['response'] as String? ?? 'No response received.';
      _aiProvider = res['provider'] as String? ?? 'offline';
      _isBackendOnline = true;
      _chatMessages.add({'role': 'assistant', 'content': reply});
    } catch (_) {
      _isBackendOnline = false;
      _aiProvider = 'offline';
      final offlineReply = OfflineDemoService.answerQuestion(
        message,
        _selectedSport,
        liveCtx,
      );
      _chatMessages.add({'role': 'assistant', 'content': offlineReply});
    } finally {
      _isChatLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _wsSubscription?.cancel();
    _wsService.dispose();
    super.dispose();
  }
}
