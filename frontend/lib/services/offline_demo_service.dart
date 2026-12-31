import 'dart:math';
import '../models/detection_frame.dart';
import '../models/player.dart';
import '../models/volleyball_data.dart';
import '../models/kabaddi_data.dart';
import '../models/kho_kho_data.dart';

/// On-device standalone simulation & rules engine so every feature works smoothly
/// on mobile even when no remote PC backend is connected.
class OfflineDemoService {
  /// Generates a realistic animated telemetry frame (1280x720 coordinate space)
  /// with 17-keypoint skeletons, motion trails, speeds, jumps, and sport events.
  static DetectionFrame generateFrame({
    required String sport,
    required int frameIndex,
  }) {
    final t = frameIndex * 0.066; // ~15 Hz simulation tick
    final players = <PlayerTrack>[];
    final count = sport == 'volleyball'
        ? 6
        : sport == 'kabaddi'
            ? 8
            : 6;

    for (int i = 0; i < count; i++) {
      final isTeamA = i < count ~/ 2;
      final phase = i * 1.15;
      final baseX = sport == 'volleyball'
          ? (isTeamA ? 240.0 + (i % 3) * 110.0 : 760.0 + (i % 3) * 110.0)
          : (isTeamA ? 280.0 + (i % 4) * 85.0 : 720.0 + (i % 4) * 85.0);
      final baseY = 230.0 + (i % 2) * 190.0;

      final dx = sin(t * (0.9 + (i % 3) * 0.25) + phase) * (sport == 'kho_kho' ? 120.0 : 75.0);
      final dy = cos(t * (0.7 + (i % 2) * 0.35) + phase) * 65.0;

      final cx = (baseX + dx).clamp(90.0, 1190.0);
      final cy = (baseY + dy).clamp(110.0, 620.0);

      final speed = (2.1 + (sin(t * 1.3 + phase).abs() * 4.8));
      final isJumping = (sport == 'volleyball' && i == 1 && (frameIndex % 45) < 8) ||
          (sport == 'kabaddi' && i == 2 && (frameIndex % 60) < 7);
      final jumpLift = isJumping ? sin(((frameIndex % 45) / 8.0) * pi).abs() * 46.0 : 0.0;

      final state = isJumping
          ? 'airborne'
          : speed > 5.4
              ? 'sprinting'
              : speed > 3.5
                  ? 'running'
                  : 'walking';

      final h = 112.0;
      final w = 48.0;
      final x = cx - w / 2;
      final y = cy - h / 2 - jumpLift;

      // Build motion trail from previous phases
      final trail = <List<double>>[];
      for (int s = 10; s >= 0; s--) {
        final ts = (frameIndex - s * 2) * 0.066;
        final tdx = sin(ts * (0.9 + (i % 3) * 0.25) + phase) * (sport == 'kho_kho' ? 120.0 : 75.0);
        final tdy = cos(ts * (0.7 + (i % 2) * 0.35) + phase) * 65.0;
        trail.add([
          (baseX + tdx).clamp(90.0, 1190.0),
          (baseY + tdy + h * 0.42).clamp(110.0, 680.0),
        ]);
      }

      // Build 17-keypoint anatomical pose skeleton inside bbox
      final pose = _buildSkeleton(cx, y, h, t + phase, isJumping);

      final jumpsCount = (frameIndex ~/ 60) + (i % 2);
      final highestJump = sport == 'volleyball' ? 54.0 + i * 4.5 : 36.0 + i * 3.0;
      final distM = 18.0 + frameIndex * (0.14 + (i % 3) * 0.03);

      players.add(PlayerTrack(
        playerId: i + 1,
        x: x,
        y: y,
        width: w,
        height: h,
        confidence: 0.86 + (i % 4) * 0.03,
        trail: trail,
        speed: speed * 2.2,
        totalDistance: distM * 12.0,
        team: isTeamA ? 'Team A' : 'Team B',
        courtZone: 'Zone ${(i % 6) + 1}',
        courtRow: i % 2 == 0 ? 'front' : 'back',
        role: i == 0 ? 'captain' : 'player',
        pose: pose,
        kinematics: KinematicsData(
          instantSpeedMps: double.parse(speed.toStringAsFixed(1)),
          avgSpeedMps: double.parse((speed * 0.72).toStringAsFixed(1)),
          maxSpeedMps: double.parse((6.2 + (i % 3) * 0.7).toStringAsFixed(1)),
          accelerationMps2: double.parse((cos(t + phase) * 3.1).toStringAsFixed(1)),
          maxAccelerationMps2: 4.8,
          totalDistanceM: double.parse(distM.toStringAsFixed(1)),
          directionChanges: 4 + (frameIndex ~/ 20) + (i % 3),
          jumpsCount: jumpsCount,
          highestJumpCm: highestJump,
          movementState: state,
          velocity: [cos(t + phase) * speed, -sin(t + phase) * speed],
        ),
      ));
    }

    VolleyballTelemetry? vb;
    KabaddiTelemetry? kb;
    KhoKhoTelemetry? kk;

    if (sport == 'volleyball') {
      final rallyActive = (frameIndex % 90) < 70;
      vb = VolleyballTelemetry(
        rallyState: rallyActive ? 'RALLY_ACTIVE' : 'SERVE',
        rallyDurationSeconds: ((frameIndex % 90) * 0.25),
        contactsCount: 1 + (frameIndex % 3),
        servingTeam: (frameIndex ~/ 90) % 2 == 0 ? 'Team A' : 'Team B',
        activeViolations: (frameIndex % 110) > 95
            ? [
                VolleyballViolation(
                  rule: 'FIVB 11.3 — Net Touch',
                  violationType: 'NET_TOUCH',
                  playerId: 2,
                  team: 'Team A',
                  confidenceScore: 0.88,
                  confidenceLevel: 'High',
                  description: 'Upper arm approached net plane during block attempt',
                  timestamp: t,
                  frameIdx: frameIndex,
                ),
              ]
            : const [],
        recentEvents: [
          VolleyballEvent(
            eventType: 'SPIKE',
            playerId: 2,
            team: 'Team A',
            jumpHeightCm: 64.5,
            confidenceLevel: 'High',
            description: 'Right-side attack jump spike',
            timestamp: t,
          ),
          VolleyballEvent(
            eventType: 'BLOCK',
            playerId: 5,
            team: 'Team B',
            jumpHeightCm: 56.0,
            confidenceLevel: 'Medium',
            description: 'Double block formation at Zone 3',
            timestamp: max(0.0, t - 1.2),
          ),
        ],
      );
    } else if (sport == 'kabaddi') {
      final active = (frameIndex % 80) < 60;
      kb = KabaddiTelemetry(
        raidState: active ? 'RAID_ACTIVE' : 'WAITING',
        activeRaiderId: 2,
        raidingTeam: 'Team A',
        raidPoints: 1 + ((frameIndex ~/ 80) % 3),
        consecutiveEmptyRaids: {'Team A': (frameIndex ~/ 90) % 3, 'Team B': 1},
        doOrDieActive: ((frameIndex ~/ 90) % 3) == 2,
        events: [
          KabaddiEvent(
            eventType: 'BAULK_CROSSED',
            raiderId: 2,
            raidingTeam: 'Team A',
            points: 0,
            description: 'Raider #2 crossed the baulk line cleanly',
            confidence: 0.94,
            timestamp: t,
          ),
          KabaddiEvent(
            eventType: 'BONUS_ATTEMPT',
            raiderId: 2,
            raidingTeam: 'Team A',
            points: 1,
            description: 'Trailing foot near bonus line',
            confidence: 0.84,
            timestamp: max(0.0, t - 1.5),
          ),
        ],
      );
    } else {
      kk = KhoKhoTelemetry(
        activeChaserId: 1,
        committedDirection: (frameIndex ~/ 40) % 2 == 0 ? 'left' : 'right',
        runnersRemaining: 3 - ((frameIndex ~/ 100) % 3),
        runnersInBatch: 3,
        events: [
          KhoKhoEvent(
            eventType: 'KHO_PASSED',
            activeChaserId: 1,
            sittingChaserId: 3,
            description: 'Valid Kho hand-touch behind sitting chaser',
            confidence: 0.91,
            timestamp: t,
          ),
          KhoKhoEvent(
            eventType: 'DIRECTION_COMMITTED',
            activeChaserId: 3,
            description: 'Chaser committed toward right post',
            confidence: 0.89,
            timestamp: max(0.0, t - 1.1),
          ),
        ],
      );
    }

    return DetectionFrame(
      type: 'telemetry',
      timestamp: t,
      frameIndex: frameIndex,
      fps: 28.4 + sin(t) * 1.4,
      sport: sport,
      playersCount: players.length,
      frameWidth: 1280,
      frameHeight: 720,
      players: players,
      volleyball: vb,
      kabaddi: kb,
      khoKho: kk,
    );
  }

  static Map<String, PoseKeypoint> _buildSkeleton(
    double cx,
    double topY,
    double h,
    double phase,
    bool jumping,
  ) {
    final swing = sin(phase * 3.0) * 10.0;
    final armLift = jumping ? -24.0 : 0.0;
    final legLift = jumping ? -14.0 : 0.0;

    PoseKeypoint kp(String name, double x, double y, [double conf = 0.92]) => PoseKeypoint(
          name: name,
          x: x,
          y: y,
          normX: (x / 1280.0).clamp(0.0, 1.0),
          normY: (y / 720.0).clamp(0.0, 1.0),
          confidence: conf,
        );

    final headY = topY + h * 0.12;
    final shY = topY + h * 0.28;
    final hipY = topY + h * 0.56;
    final kneeY = topY + h * 0.78 + legLift * 0.5;
    final ankleY = topY + h * 0.96 + legLift;

    return {
      'nose': kp('nose', cx, headY),
      'left_eye': kp('left_eye', cx - 4, headY - 3),
      'right_eye': kp('right_eye', cx + 4, headY - 3),
      'left_ear': kp('left_ear', cx - 7, headY - 1),
      'right_ear': kp('right_ear', cx + 7, headY - 1),
      'left_shoulder': kp('left_shoulder', cx - 14, shY),
      'right_shoulder': kp('right_shoulder', cx + 14, shY),
      'left_elbow': kp('left_elbow', cx - 20 - swing * 0.4, shY + 18 + armLift * 0.6),
      'right_elbow': kp('right_elbow', cx + 20 + swing * 0.4, shY + 18 + armLift * 0.6),
      'left_wrist': kp('left_wrist', cx - 16 - swing * 0.7, shY + 34 + armLift),
      'right_wrist': kp('right_wrist', cx + 16 + swing * 0.7, shY + 34 + armLift),
      'left_hip': kp('left_hip', cx - 9, hipY),
      'right_hip': kp('right_hip', cx + 9, hipY),
      'left_knee': kp('left_knee', cx - 11 + swing * 0.6, kneeY),
      'right_knee': kp('right_knee', cx + 11 - swing * 0.6, kneeY),
      'left_ankle': kp('left_ankle', cx - 10 + swing, ankleY),
      'right_ankle': kp('right_ankle', cx + 10 - swing, ankleY),
    };
  }

  static Map<String, dynamic> getMatchReport(String sport) {
    final labels = {
      'volleyball': 'Volleyball Live Match (Demo)',
      'kabaddi': 'Kabaddi Live Match (Demo)',
      'kho_kho': 'Kho Kho Live Match (Demo)',
    };
    final events = sport == 'volleyball'
        ? [
            {'timestamp': 14.2, 'formatted_time': '00:14', 'event_type': 'SPIKE', 'player_id': 2, 'details': 'Power spike from Zone 4 (64 cm jump)', 'confidence': 0.94},
            {'timestamp': 38.5, 'formatted_time': '00:38', 'event_type': 'BLOCK', 'player_id': 5, 'details': 'Double block deflection at net', 'confidence': 0.89},
            {'timestamp': 71.0, 'formatted_time': '01:11', 'event_type': 'VIOLATION', 'player_id': 3, 'details': 'Back-row attack line proximity check', 'confidence': 0.82},
            {'timestamp': 112.4, 'formatted_time': '01:52', 'event_type': 'SPIKE', 'player_id': 1, 'details': 'Quick set middle attack', 'confidence': 0.91},
            {'timestamp': 168.0, 'formatted_time': '02:48', 'event_type': 'BLOCK', 'player_id': 6, 'details': 'Solo block stop at Zone 2', 'confidence': 0.87},
          ]
        : sport == 'kabaddi'
            ? [
                {'timestamp': 18.0, 'formatted_time': '00:18', 'event_type': 'RAID', 'player_id': 2, 'details': 'Successful baulk crossing & toe touch', 'confidence': 0.93},
                {'timestamp': 52.3, 'formatted_time': '00:52', 'event_type': 'TACKLE', 'player_id': 6, 'details': 'Ankle hold chain tackle', 'confidence': 0.90},
                {'timestamp': 94.0, 'formatted_time': '01:34', 'event_type': 'RAID', 'player_id': 1, 'details': 'Bonus point attempt under Do-or-Die', 'confidence': 0.86},
                {'timestamp': 140.7, 'formatted_time': '02:20', 'event_type': 'VIOLATION', 'player_id': 4, 'details': 'Lobby line step review', 'confidence': 0.80},
              ]
            : [
                {'timestamp': 12.5, 'formatted_time': '00:12', 'event_type': 'KHO', 'player_id': 1, 'details': 'Quick Kho hand transfer behind chaser #3', 'confidence': 0.92},
                {'timestamp': 45.2, 'formatted_time': '00:45', 'event_type': 'KHO', 'player_id': 3, 'details': 'Post dive & turn direction committed', 'confidence': 0.88},
                {'timestamp': 83.0, 'formatted_time': '01:23', 'event_type': 'VIOLATION', 'player_id': 2, 'details': 'Early get-up / direction change check', 'confidence': 0.83},
                {'timestamp': 134.8, 'formatted_time': '02:14', 'event_type': 'KHO', 'player_id': 5, 'details': 'Runner tagged near central lane', 'confidence': 0.94},
              ];

    return {
      'match_id': 'offline-demo',
      'title': labels[sport] ?? 'Match Analysis (Demo)',
      'sport': sport,
      'status': 'offline_demo',
      'duration_formatted': '00:05:00',
      'duration_sec': 300.0,
      'fps': 28.6,
      'players_detected': 6,
      'active_players': 6,
      'total_distance_km': 1.42,
      'total_jumps': sport == 'volleyball' ? 28 : 12,
      'max_speed_mps': 7.4,
      'avg_speed_mps': 3.6,
      'sport_summary': {'mode': 'on_device_demo'},
      'players': List.generate(6, (i) {
        final team = i < 3 ? 'Team A' : 'Team B';
        return {
          'player_id': i + 1,
          'jersey_number': '#${i + 1}',
          'team': team,
          'role': i == 0 ? 'captain' : 'player',
          'total_distance_m': (205 + i * 24).toDouble(),
          'max_speed_mps': double.parse((6.1 + (i % 3) * 0.65).toStringAsFixed(1)),
          'avg_speed_mps': double.parse((3.1 + (i % 3) * 0.35).toStringAsFixed(1)),
          'max_acceleration_mps2': double.parse((3.9 + (i % 2) * 0.7).toStringAsFixed(1)),
          'jumps_count': sport == 'volleyball' ? 4 + i : 1 + (i % 3),
          'highest_jump_cm': double.parse((48.0 + i * 3.8).toStringAsFixed(1)),
          'avg_jump_height_cm': double.parse((39.0 + i * 2.4).toStringAsFixed(1)),
          'court_coverage_pct': double.parse((36.0 + i * 5.2).toStringAsFixed(1)),
          'direction_changes': 14 + i * 3,
          'movement_state': i % 2 == 0 ? 'running' : 'walking',
        };
      }),
      'events': events,
      'timeline_markers': events
          .map((e) => {
                'timestamp': e['timestamp'],
                'formatted_time': e['formatted_time'],
                'event_type': e['event_type'],
                'player_id': e['player_id'],
                'description': e['details'],
                'confidence': e['confidence'],
              })
          .toList(),
    };
  }

  static Map<String, dynamic> getPlayerReport(int playerId, String sport) {
    final speedPts = List.generate(24, (i) {
      final t = i * 5.0;
      return {'timestamp': t, 'speed_mps': double.parse((2.4 + sin(i * 0.55 + playerId).abs() * 4.5).toStringAsFixed(2))};
    });
    final accelPts = List.generate(24, (i) {
      final t = i * 5.0;
      return {'timestamp': t, 'acceleration_mps2': double.parse((cos(i * 0.7 + playerId) * 3.6).toStringAsFixed(2))};
    });
    final distPts = List.generate(24, (i) {
      final t = i * 5.0;
      return {'timestamp': t, 'distance_m': double.parse((i * 10.5 + playerId * 3.0).toStringAsFixed(1))};
    });
    final jumps = List.generate(8, (i) {
      final sec = 15 + i * 32;
      final mm = (sec ~/ 60).toString().padLeft(2, '0');
      final ss = (sec % 60).toString().padLeft(2, '0');
      return {
        'timestamp': sec.toDouble(),
        'formatted_time': '$mm:$ss',
        'height_cm': double.parse((42.0 + (i * 5 + playerId * 3) % 24).toStringAsFixed(1)),
        'type': i.isEven ? 'spike' : 'block',
        'confidence': 0.85 + (i % 3) * 0.04,
      };
    });

    return {
      'player_id': playerId,
      'jersey_number': '#$playerId',
      'team': playerId <= 3 ? 'Team A' : 'Team B',
      'sport': sport,
      'total_distance_m': 241.5 + playerId * 12,
      'max_speed_mps': 7.1,
      'avg_speed_mps': 3.5,
      'max_acceleration_mps2': 4.4,
      'jumps_count': jumps.length,
      'highest_jump_cm': jumps.map((j) => j['height_cm'] as double).reduce(max),
      'avg_jump_height_cm': 49.3,
      'court_coverage_pct': 46.8,
      'direction_changes': 21,
      'movement_state': 'running',
      'speed_over_time': speedPts,
      'acceleration_over_time': accelPts,
      'distance_over_time': distPts,
      'jump_timeline': jumps,
      'event_timeline': const [],
    };
  }

  static List<Map<String, dynamic>> getCameraSources() => [
        {'id': 'synthetic', 'name': 'Synthetic Court Simulator (On-Device)'},
        {'id': 'camera_0', 'name': 'Backend Camera 0 (Requires PC Server)'},
      ];

  static Map<String, dynamic> getHardwareSpecs() => {
        'primary_device': 'on-device mobile',
        'platform': 'Android Standalone',
        'cpu_count': 8,
        'device_name': 'Local On-Device Demo Engine (Connect PC server for YOLOv8)',
      };

  static Map<String, dynamic> getOfflineStatus() => {
        'offline_ready': true,
        'mode': 'standalone_demo',
        'message': 'Running locally on device without requiring internet.',
      };

  /// Built-in offline sports rules & tactics knowledge base (zero internet needed).
  static String answerQuestion(String question, String sport, String liveContext) {
    final q = question.toLowerCase();

    if (q.contains('dimension') || q.contains('size') || q.contains('court') || q.contains('line')) {
      if (sport == 'kabaddi') {
        return 'Kabaddi Court (Standard Men): 13m × 10m.\n'
            '• Mid line divides the two halves (6.5m each).\n'
            '• Baulk line: 3.75m from the mid line.\n'
            '• Bonus line: 1m beyond the baulk line (active when 6+ defenders are on court).\n'
            '• Lobby strips: 1m wide on each side (become active only after a touch).';
      } else if (sport == 'kho_kho') {
        return 'Kho Kho Field (Standard): 27m × 16m.\n'
            '• Central lane: 24m × 30cm between the two wooden posts.\n'
            '• 8 cross-lanes spaced evenly (2.30m apart) where chasers sit facing alternate directions.\n'
            '• Free zones: 1.5m wide behind each post.';
      }
      return 'Volleyball Court (FIVB Standard): 18m × 9m.\n'
          '• Attack line (3m line): 3m back from the center line.\n'
          '• Net height: 2.43m (Men) / 2.24m (Women).\n'
          '• Free zone: at least 3m around all boundary lines.';
    }

    if (q.contains('foul') || q.contains('violation') || q.contains('penalty') || q.contains('fault')) {
      if (sport == 'kabaddi') {
        return 'Common Kabaddi Violations:\n'
            '• Failing to cross the baulk line on a raid (unless a defender is touched).\n'
            '• Stepping into the lobby before any player contact.\n'
            '• Crossing the boundary line while out of play.\n'
            '• Do-or-Die Raid (after 2 consecutive empty raids): raider must score or is declared OUT.';
      } else if (sport == 'kho_kho') {
        return 'Common Kho Kho Violations:\n'
            '• Direction foul: active chaser reversing direction outside the free zone.\n'
            '• Early get-up: sitting chaser rising before receiving a valid Kho touch.\n'
            '• Crossing the central lane while chasing.\n'
            '• Fake Kho or speaking without touching the back cleanly.';
      }
      return 'Common Volleyball Violations (FIVB):\n'
          '• Net touch: contacting the top band/net while playing the ball.\n'
          '• Four hits: team touches the ball more than 3 times (block does not count).\n'
          '• Double contact / Lift (catch & throw).\n'
          '• Back-row attack fault: jumping on/ahead of the 3m line to hit above net height.\n'
          '• Rotation / overlap fault at the moment of service.';
    }

    if (q.contains('score') || q.contains('point') || q.contains('win') || q.contains('bonus')) {
      if (sport == 'kabaddi') {
        return 'Kabaddi Scoring:\n'
            '• Touch point: +1 per defender tagged.\n'
            '• Bonus point: +1 when raider crosses bonus line with trailing foot lifted (6+ defenders).\n'
            '• Super Tackle: +2 when 3 or fewer defenders tackle a raider.\n'
            '• All-Out: +2 bonus points when the whole opposing team is out.';
      } else if (sport == 'kho_kho') {
        return 'Kho Kho Scoring:\n'
            '• +1 point for each valid runner tagged out.\n'
            '• Runners enter in batches of 3; once all 3 are out, the next batch enters.\n'
            '• Two turns per side (chasing & defending); highest total score wins.';
      }
      return 'Volleyball Scoring (Rally Point):\n'
          '• Every rally scores 1 point for the winning side.\n'
          '• Sets 1–4 played to 25 (win by 2).\n'
          '• Deciding Set 5 played to 15 (win by 2). Best of 5 sets wins the match.';
    }

    if (q.contains('connect') || q.contains('server') || q.contains('backend') || q.contains('internet') || q.contains('ip')) {
      return 'No internet is required! The app works standalone on your phone in On-Device Mode.\n'
          'To stream live YOLOv8 video from your PC backend:\n'
          '1. Run SportsAnalyzerAI.exe (or uvicorn) on your PC on the same Wi-Fi.\n'
          '2. Open Settings (⚙) → Backend Server URL.\n'
          '3. Enter your PC IP (e.g., 192.168.1.10:8000) and tap Connect.';
    }

    if (q.contains('jump') || q.contains('speed') || q.contains('live') || q.contains('status') || q.contains('stat')) {
      return 'Live Telemetry Context (On-Device):\n'
          '${liveContext.isNotEmpty ? liveContext : "Start the feed in Live Analysis to track speeds, jumps, and player zones."}\n'
          'Tip: Tap the Analytics icon to inspect individual player speed/acceleration/jump charts.';
    }

    // Default helpful response
    final niceSport = sport.toUpperCase().replaceAll('_', ' ');
    return 'Offline Rules Assistant ($niceSport):\n'
        'Try asking about:\n'
        '• "$niceSport court dimensions"\n'
        '• "common fouls and violations"\n'
        '• "scoring rules"\n'
        '• "how to connect to my PC server"\n'
        '• "live stats status"\n\n'
        '${liveContext.isNotEmpty ? "Context: $liveContext" : ""}';
  }
}
