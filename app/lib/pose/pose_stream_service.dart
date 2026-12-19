/// Cross-platform Pose Stream controller and 30 FPS Interactive Kinematic
/// 3D Demo Pose Generator for PhysioMirror.
///
/// Uses conditional imports (`pose_stream_web.dart` on Flutter Web via
/// `dart:js_interop`, `pose_stream_stub.dart` on non-web/test targets).
library;

import 'dart:async';
import 'dart:math' as math;

import '../biomechanics/imu_deskew.dart';
import '../biomechanics/pose_landmark.dart';
import '../core/models/protocol_models.dart';
import 'pose_stream_stub.dart'
    if (dart.library.js_interop) 'pose_stream_web.dart' as platform;

/// Active input source driving the deterministic BiomechanicsEngine.
enum PoseStreamMode {
  liveWebcam,
  interactiveDemo,
}

/// Interactive judge/demo scenarios for testing live biomechanics & clinical safety
/// without needing to stand 6 ft back from a laptop webcam.
enum DemoFaultInjection {
  none,
  cleanRep,
  kneeValgus,
  looseClothingOcclusion,
  safeRomBreach,
  fastDrop,
}

/// Cross-platform pose stream abstraction consumed by Calibration & Session HUDs.
abstract class PoseStreamService {
  factory PoseStreamService() => platform.createPlatformPoseStreamService();

  /// Fixed Flutter Web `HtmlElementView` viewType for the mirrored live webcam.
  static const String defaultWebVideoViewType = 'physiomirror-webcam-view';

  /// Live stream of volatile RAM-only 3D pose landmark frames (30–60 FPS).
  Stream<PoseFrame> get frames;

  /// Current tracking source mode.
  PoseStreamMode get mode;

  /// Whether the live browser/device camera is actively streaming frames.
  bool get isCameraRunning;

  /// Plain-language recovery message if camera access was denied or unavailable.
  String? get cameraError;

  /// Registered Flutter Web `HtmlElementView` viewType string.
  String get webVideoViewType;

  /// Starts the browser webcam + local MediaPipe PoseLandmarker (RAM-only).
  /// Returns `false` gracefully with [cameraError] set if denied/unavailable.
  Future<bool> startLiveCamera();

  /// Stops active webcam or interactive demo streaming immediately.
  Future<void> stop();

  /// Runs a smooth 30 FPS realistic 3D kinematic body generator matching [protocol].
  void startInteractiveDemo(ExerciseProtocol protocol);

  /// Injects a live clinical scenario into the interactive 3D pose generator.
  void injectDemoScenario(DemoFaultInjection injection);

  /// Releases all timers, streams, and camera tracks cleanly.
  void dispose();
}

/// Convenience top-level constructor matching conditional export conventions.
PoseStreamService createPoseStreamService() =>
    platform.createPlatformPoseStreamService();

/// Pure Dart 30 FPS anatomically proportioned 3D body generator for all 6
/// locked orthopedic protocols.
///
/// Emits camera-space landmarks tilted at the default floor-propped phone angle
/// (`17.4°` pitch, `0.4°` roll) so `ImuDeskew` performs genuine real-time
/// gravity deskewing and `naive2dAngleDeg` accurately reflects tilted 2D error.
class InteractiveKinematicPoseGenerator {
  InteractiveKinematicPoseGenerator({
    this.simulatedFloorPitchDeg = 17.4,
    this.simulatedFloorRollDeg = 0.4,
  });

  final double simulatedFloorPitchDeg;
  final double simulatedFloorRollDeg;

  ExerciseProtocol _protocol = ExerciseProtocol.allProtocols.first;
  DemoFaultInjection _activeInjection = DemoFaultInjection.none;
  double _elapsedSec = 0.0;
  double _injectionRemainingSec = 0.0;
  double _injectionElapsedSec = 0.0;

  void configureProtocol(ExerciseProtocol protocol) {
    _protocol = protocol;
    _elapsedSec = 0.0;
    _activeInjection = DemoFaultInjection.none;
    _injectionRemainingSec = 0.0;
    _injectionElapsedSec = 0.0;
  }

  void injectScenario(DemoFaultInjection injection) {
    _activeInjection = injection;
    _injectionElapsedSec = 0.0;
    switch (injection) {
      case DemoFaultInjection.none:
        _injectionRemainingSec = 0.0;
        break;
      case DemoFaultInjection.cleanRep:
        _elapsedSec = 0.0;
        _injectionRemainingSec = 7.0;
        break;
      case DemoFaultInjection.kneeValgus:
        _injectionRemainingSec = 4.5;
        break;
      case DemoFaultInjection.looseClothingOcclusion:
        _injectionRemainingSec = 4.0;
        break;
      case DemoFaultInjection.safeRomBreach:
        _injectionRemainingSec = 3.5;
        break;
      case DemoFaultInjection.fastDrop:
        _injectionRemainingSec = 2.6;
        break;
    }
  }

  /// Generates the next 30 FPS [PoseFrame] at [dtSec] step.
  PoseFrame nextFrame(DateTime timestamp, {double dtSec = 1.0 / 30.0}) {
    _elapsedSec += dtSec;
    if (_injectionRemainingSec > 0.0) {
      _injectionElapsedSec += dtSec;
      _injectionRemainingSec -= dtSec;
      if (_injectionRemainingSec <= 0.0) {
        _activeInjection = DemoFaultInjection.none;
        _injectionRemainingSec = 0.0;
        _injectionElapsedSec = 0.0;
      }
    }

    final worldMap = _buildWorldPoseForProtocol();
    final cameraMap = <int, Landmark3D>{};

    worldMap.forEach((index, worldLm) {
      final tilted = ImuDeskew.tiltPointForSimulation(
        worldLm,
        pitchDeg: simulatedFloorPitchDeg,
        rollDeg: simulatedFloorRollDeg,
      );
      cameraMap[index] = tilted;
    });

    return PoseFrame(
      timestamp: timestamp,
      landmarks: cameraMap,
      isLiveCamera: false,
    );
  }

  /// Smooth normalized movement envelope in `[0.0, 1.0]` representing:
  /// READY -> ECCENTRIC -> ISO_HOLD -> CONCENTRIC -> READY.
  double _cycleEnvelope({
    required double readySec,
    required double eccentricSec,
    required double holdSec,
    required double concentricSec,
  }) {
    final total = readySec + eccentricSec + holdSec + concentricSec;
    final t = _elapsedSec % total;
    if (t < readySec) return 0.0;
    if (t < readySec + eccentricSec) {
      final p = (t - readySec) / eccentricSec;
      return _smoothStep(p);
    }
    if (t < readySec + eccentricSec + holdSec) {
      return 1.0;
    }
    final p = (t - readySec - eccentricSec - holdSec) / concentricSec;
    return 1.0 - _smoothStep(p);
  }

  static double _smoothStep(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3.0 - 2.0 * x);
  }

  Map<int, Landmark3D> _buildWorldPoseForProtocol() {
    switch (_protocol.protocolId) {
      case 'mini_box_squat':
        return _buildMiniSquatWorld();
      case 'terminal_knee_extension':
        return _buildTerminalKneeExtWorld();
      case 'shoulder_abduction':
        return _buildShoulderAbductionWorld();
      case 'glute_bridge':
        return _buildGluteBridgeWorld();
      case 'standing_hip_abduction':
        return _buildStandingHipAbdWorld();
      case 'single_leg_stance':
        return _buildSingleLegStanceWorld();
      default:
        return _buildMiniSquatWorld();
    }
  }

  Map<int, Landmark3D> _buildMiniSquatWorld() {
    double env = _cycleEnvelope(
      readySec: 0.9,
      eccentricSec: 1.8,
      holdSec: 1.9,
      concentricSec: 1.6,
    );
    double targetFlexDeg = 72.0;
    double leftValgusMeters = 0.0;
    double kneeVisibility = 0.95;

    if (_activeInjection == DemoFaultInjection.kneeValgus) {
      env = 0.85;
      targetFlexDeg = 68.0;
      leftValgusMeters = 0.062; // ~16° inward valgus collapse (> 8° threshold).
    } else if (_activeInjection == DemoFaultInjection.looseClothingOcclusion) {
      env = 0.75;
      targetFlexDeg = 64.0;
      leftValgusMeters = 0.055; // Present beneath kurta — MUST be paused!
      kneeVisibility = 0.42; // Strictly < 0.65 occlusion threshold.
    } else if (_activeInjection == DemoFaultInjection.safeRomBreach) {
      env = 1.0;
      // Breaches 95° Safe ROM Ceiling cleanly without triggering sustained +3° lockout.
      targetFlexDeg = 97.4;
    } else if (_activeInjection == DemoFaultInjection.fastDrop) {
      // Rapid uncontrolled drop (>150°/s) during first 0.4s of injection.
      final p = (_injectionElapsedSec / 0.35).clamp(0.0, 1.0);
      env = p < 1.0 ? p : 1.0 - ((_injectionElapsedSec - 0.35) / 1.5).clamp(0.0, 1.0);
      targetFlexDeg = 78.0;
    }

    final flexDeg = targetFlexDeg * env;
    final halfRad = (flexDeg * 0.5) * math.pi / 180.0;
    const segLen = 0.42;

    final kneeY = segLen * math.cos(halfRad);
    final kneeZ = -segLen * math.sin(halfRad);
    final ankleY = 2.0 * kneeY;

    // Subtle natural torso pitch forward during squat (~8°, safe below 25°).
    final torsoLeanRad = (8.0 * env) * math.pi / 180.0;
    final shoulderY = -0.50 * math.cos(torsoLeanRad);
    final shoulderZ = -0.50 * math.sin(torsoLeanRad);

    // Slight natural knee outward flare on clean reps for 2D/3D visibility.
    const hipX = 0.115;
    final leftKneeX = hipX - leftValgusMeters;
    const rightKneeX = -hipX;

    // Vertical drop in screen space so the whole figure descends naturally.
    final hipDropScreen = (0.84 - ankleY) * 0.42;

    return _projectToNormalized({
      LandmarkIndex.nose: Landmark3D(x: 0.0, y: shoulderY - 0.18, z: shoulderZ - 0.03),
      LandmarkIndex.leftShoulder: Landmark3D(x: 0.19, y: shoulderY, z: shoulderZ),
      LandmarkIndex.rightShoulder: Landmark3D(x: -0.19, y: shoulderY, z: shoulderZ),
      LandmarkIndex.leftElbow: Landmark3D(
        x: 0.25,
        y: shoulderY + 0.24 - 0.08 * env,
        z: shoulderZ - 0.18 * env,
      ),
      LandmarkIndex.rightElbow: Landmark3D(
        x: -0.25,
        y: shoulderY + 0.24 - 0.08 * env,
        z: shoulderZ - 0.18 * env,
      ),
      LandmarkIndex.leftWrist: Landmark3D(
        x: 0.22,
        y: shoulderY + 0.36 - 0.24 * env,
        z: shoulderZ - 0.38 * env,
      ),
      LandmarkIndex.rightWrist: Landmark3D(
        x: -0.22,
        y: shoulderY + 0.36 - 0.24 * env,
        z: shoulderZ - 0.38 * env,
      ),
      LandmarkIndex.leftHip: const Landmark3D(x: hipX, y: 0.0, z: 0.0),
      LandmarkIndex.rightHip: const Landmark3D(x: -hipX, y: 0.0, z: 0.0),
      LandmarkIndex.leftKnee: Landmark3D(
        x: leftKneeX,
        y: kneeY,
        z: kneeZ,
        visibility: kneeVisibility,
      ),
      LandmarkIndex.rightKnee: Landmark3D(
        x: rightKneeX,
        y: kneeY,
        z: kneeZ,
        visibility: kneeVisibility,
      ),
      LandmarkIndex.leftAnkle: Landmark3D(x: hipX, y: ankleY, z: 0.0),
      LandmarkIndex.rightAnkle: Landmark3D(x: -hipX, y: ankleY, z: 0.0),
      LandmarkIndex.leftFootIndex: Landmark3D(x: hipX + 0.02, y: ankleY + 0.04, z: -0.11),
      LandmarkIndex.rightFootIndex: Landmark3D(x: -hipX - 0.02, y: ankleY + 0.04, z: -0.11),
    }, screenYOffset: hipDropScreen);
  }

  Map<int, Landmark3D> _buildTerminalKneeExtWorld() {
    double env = _cycleEnvelope(
      readySec: 0.9,
      eccentricSec: 1.6,
      holdSec: 3.3,
      concentricSec: 1.6,
    );
    double targetExtDeg = 176.0;
    double kneeVis = 0.95;

    if (_activeInjection == DemoFaultInjection.looseClothingOcclusion) {
      env = 0.8;
      kneeVis = 0.42;
    } else if (_activeInjection == DemoFaultInjection.safeRomBreach) {
      env = 1.0;
      targetExtDeg = 184.8; // Hyperextension past 183° safe ceiling.
    } else if (_activeInjection == DemoFaultInjection.fastDrop) {
      final p = (_injectionElapsedSec / 0.35).clamp(0.0, 1.0);
      env = 1.0 - p;
    }

    final extDeg = 136.0 + (targetExtDeg - 136.0) * env;
    final bendRad = (180.0 - extDeg) * math.pi / 180.0;
    const seg = 0.42;

    final ankleX = seg + seg * math.cos(bendRad);
    final ankleY = seg * math.sin(bendRad);

    return _projectToNormalized({
      LandmarkIndex.nose: const Landmark3D(x: -0.02, y: -0.66, z: 0.0),
      LandmarkIndex.leftShoulder: const Landmark3D(x: 0.0, y: -0.48, z: 0.08),
      LandmarkIndex.rightShoulder: const Landmark3D(x: 0.0, y: -0.48, z: -0.08),
      LandmarkIndex.leftElbow: const Landmark3D(x: 0.06, y: -0.22, z: 0.12),
      LandmarkIndex.rightElbow: const Landmark3D(x: 0.06, y: -0.22, z: -0.12),
      LandmarkIndex.leftWrist: const Landmark3D(x: 0.22, y: -0.06, z: 0.10),
      LandmarkIndex.rightWrist: const Landmark3D(x: 0.22, y: -0.06, z: -0.10),
      LandmarkIndex.leftHip: const Landmark3D(x: 0.0, y: 0.0, z: 0.08),
      LandmarkIndex.rightHip: const Landmark3D(x: 0.0, y: 0.0, z: -0.08),
      LandmarkIndex.leftKnee: Landmark3D(x: seg, y: 0.0, z: 0.08, visibility: kneeVis),
      LandmarkIndex.rightKnee: Landmark3D(x: seg, y: 0.0, z: -0.08, visibility: kneeVis),
      LandmarkIndex.leftAnkle: Landmark3D(x: ankleX, y: ankleY, z: 0.08),
      LandmarkIndex.rightAnkle: Landmark3D(x: ankleX, y: ankleY, z: -0.08),
      LandmarkIndex.leftFootIndex: Landmark3D(x: ankleX + 0.06, y: ankleY - 0.04, z: 0.08),
      LandmarkIndex.rightFootIndex: Landmark3D(x: ankleX + 0.06, y: ankleY - 0.04, z: -0.08),
    }, screenXOffset: -0.12);
  }

  Map<int, Landmark3D> _buildShoulderAbductionWorld() {
    double env = _cycleEnvelope(
      readySec: 0.9,
      eccentricSec: 1.8,
      holdSec: 2.3,
      concentricSec: 1.8,
    );
    double targetAbdDeg = 98.0;
    double shrugY = 0.0;
    double shoulderVis = 0.95;

    if (_activeInjection == DemoFaultInjection.kneeValgus) {
      env = 0.9;
      shrugY = -0.095; // ~14° right shoulder trap shrug (> 10°).
    } else if (_activeInjection == DemoFaultInjection.looseClothingOcclusion) {
      env = 0.8;
      shoulderVis = 0.42;
    } else if (_activeInjection == DemoFaultInjection.safeRomBreach) {
      env = 1.0;
      targetAbdDeg = 132.2; // > 130° safe ceiling.
    } else if (_activeInjection == DemoFaultInjection.fastDrop) {
      final p = (_injectionElapsedSec / 0.35).clamp(0.0, 1.0);
      env = 1.0 - p;
    }

    final abdDeg = 14.0 + (targetAbdDeg - 14.0) * env;
    final abdRad = abdDeg * math.pi / 180.0;
    const rShX = -0.19;
    final rShY = -0.50 + shrugY;

    final rElbX = rShX - 0.28 * math.sin(abdRad);
    final rElbY = rShY + 0.28 * math.cos(abdRad);
    final rWriX = rShX - 0.54 * math.sin(abdRad);
    final rWriY = rShY + 0.54 * math.cos(abdRad);

    return _projectToNormalized({
      LandmarkIndex.nose: const Landmark3D(x: 0.0, y: -0.68, z: -0.03),
      LandmarkIndex.leftShoulder: const Landmark3D(x: 0.19, y: -0.50, z: 0.0),
      LandmarkIndex.rightShoulder: Landmark3D(
        x: rShX,
        y: rShY,
        z: 0.0,
        visibility: shoulderVis,
      ),
      LandmarkIndex.leftElbow: const Landmark3D(x: 0.23, y: -0.22, z: 0.0),
      LandmarkIndex.rightElbow: Landmark3D(x: rElbX, y: rElbY, z: 0.0),
      LandmarkIndex.leftWrist: const Landmark3D(x: 0.25, y: 0.04, z: 0.0),
      LandmarkIndex.rightWrist: Landmark3D(x: rWriX, y: rWriY, z: 0.0),
      LandmarkIndex.leftHip: const Landmark3D(x: 0.11, y: 0.0, z: 0.0),
      LandmarkIndex.rightHip: const Landmark3D(x: -0.11, y: 0.0, z: 0.0),
      LandmarkIndex.leftKnee: const Landmark3D(x: 0.11, y: 0.42, z: 0.0),
      LandmarkIndex.rightKnee: const Landmark3D(x: -0.11, y: 0.42, z: 0.0),
      LandmarkIndex.leftAnkle: const Landmark3D(x: 0.11, y: 0.84, z: 0.0),
      LandmarkIndex.rightAnkle: const Landmark3D(x: -0.11, y: 0.84, z: 0.0),
      LandmarkIndex.leftFootIndex: const Landmark3D(x: 0.12, y: 0.88, z: -0.10),
      LandmarkIndex.rightFootIndex: const Landmark3D(x: -0.12, y: 0.88, z: -0.10),
    });
  }

  Map<int, Landmark3D> _buildGluteBridgeWorld() {
    double env = _cycleEnvelope(
      readySec: 0.9,
      eccentricSec: 1.7,
      holdSec: 3.3,
      concentricSec: 1.7,
    );
    double hipY = 0.28 - 0.145 * env; // 0.28 (~125°) -> 0.135 (~174°).
    double hipSagDelta = 0.0;
    double hipVis = 0.95;

    if (_activeInjection == DemoFaultInjection.kneeValgus) {
      env = 0.9;
      hipY = 0.14;
      hipSagDelta = 0.055; // Pelvic drop asymmetry (>8°).
    } else if (_activeInjection == DemoFaultInjection.looseClothingOcclusion) {
      env = 0.8;
      hipVis = 0.42;
    } else if (_activeInjection == DemoFaultInjection.safeRomBreach) {
      env = 1.0;
      hipY = 0.095; // Lumbar over-arch > 185° ceiling.
    } else if (_activeInjection == DemoFaultInjection.fastDrop) {
      final p = (_injectionElapsedSec / 0.35).clamp(0.0, 1.0);
      hipY = 0.135 + 0.145 * p;
    }

    return _projectToNormalized({
      LandmarkIndex.nose: const Landmark3D(x: -0.58, y: 0.22, z: 0.0),
      LandmarkIndex.leftShoulder: const Landmark3D(x: -0.42, y: 0.28, z: 0.10),
      LandmarkIndex.rightShoulder: const Landmark3D(x: -0.42, y: 0.28, z: -0.10),
      LandmarkIndex.leftElbow: const Landmark3D(x: -0.22, y: 0.30, z: 0.14),
      LandmarkIndex.rightElbow: const Landmark3D(x: -0.22, y: 0.30, z: -0.14),
      LandmarkIndex.leftWrist: const Landmark3D(x: 0.02, y: 0.31, z: 0.14),
      LandmarkIndex.rightWrist: const Landmark3D(x: 0.02, y: 0.31, z: -0.14),
      LandmarkIndex.leftHip: Landmark3D(x: 0.0, y: hipY, z: 0.10, visibility: hipVis),
      LandmarkIndex.rightHip: Landmark3D(
        x: 0.0,
        y: hipY + hipSagDelta,
        z: -0.10,
        visibility: hipVis,
      ),
      LandmarkIndex.leftKnee: const Landmark3D(x: 0.36, y: 0.02, z: 0.10),
      LandmarkIndex.rightKnee: const Landmark3D(x: 0.36, y: 0.02, z: -0.10),
      LandmarkIndex.leftAnkle: const Landmark3D(x: 0.50, y: 0.30, z: 0.10),
      LandmarkIndex.rightAnkle: const Landmark3D(x: 0.50, y: 0.30, z: -0.10),
      LandmarkIndex.leftFootIndex: const Landmark3D(x: 0.60, y: 0.30, z: 0.10),
      LandmarkIndex.rightFootIndex: const Landmark3D(x: 0.60, y: 0.30, z: -0.10),
    });
  }

  Map<int, Landmark3D> _buildStandingHipAbdWorld() {
    double env = _cycleEnvelope(
      readySec: 0.9,
      eccentricSec: 1.6,
      holdSec: 2.3,
      concentricSec: 1.6,
    );
    double targetAbdDeg = 34.0;
    double pelvicHikeY = 0.0;
    double hipVis = 0.95;

    if (_activeInjection == DemoFaultInjection.kneeValgus) {
      env = 0.9;
      pelvicHikeY = -0.055; // ~14° pelvic hike (> 9°).
    } else if (_activeInjection == DemoFaultInjection.looseClothingOcclusion) {
      env = 0.8;
      hipVis = 0.42;
    } else if (_activeInjection == DemoFaultInjection.safeRomBreach) {
      env = 1.0;
      targetAbdDeg = 50.2; // > 48° ceiling.
    } else if (_activeInjection == DemoFaultInjection.fastDrop) {
      final p = (_injectionElapsedSec / 0.32).clamp(0.0, 1.0);
      env = 1.0 - p;
    }

    final abdRad = (targetAbdDeg * env) * math.pi / 180.0;
    final rKneeX = -0.11 - 0.42 * math.sin(abdRad);
    final rKneeY = 0.42 * math.cos(abdRad);
    final rAnkleX = -0.11 - 0.84 * math.sin(abdRad);
    final rAnkleY = 0.84 * math.cos(abdRad);

    return _projectToNormalized({
      LandmarkIndex.nose: const Landmark3D(x: 0.0, y: -0.68, z: -0.03),
      LandmarkIndex.leftShoulder: const Landmark3D(x: 0.19, y: -0.50, z: 0.0),
      LandmarkIndex.rightShoulder: const Landmark3D(x: -0.19, y: -0.50, z: 0.0),
      LandmarkIndex.leftElbow: const Landmark3D(x: 0.25, y: -0.22, z: 0.0),
      LandmarkIndex.rightElbow: const Landmark3D(x: -0.25, y: -0.22, z: 0.0),
      LandmarkIndex.leftWrist: const Landmark3D(x: 0.30, y: 0.0, z: -0.04),
      LandmarkIndex.rightWrist: const Landmark3D(x: -0.28, y: 0.02, z: 0.0),
      LandmarkIndex.leftHip: Landmark3D(x: 0.11, y: 0.0, z: 0.0, visibility: hipVis),
      LandmarkIndex.rightHip: Landmark3D(
        x: -0.11,
        y: pelvicHikeY,
        z: 0.0,
        visibility: hipVis,
      ),
      LandmarkIndex.leftKnee: const Landmark3D(x: 0.11, y: 0.42, z: 0.0),
      LandmarkIndex.rightKnee: Landmark3D(x: rKneeX, y: rKneeY, z: 0.0),
      LandmarkIndex.leftAnkle: const Landmark3D(x: 0.11, y: 0.84, z: 0.0),
      LandmarkIndex.rightAnkle: Landmark3D(x: rAnkleX, y: rAnkleY, z: 0.0),
      LandmarkIndex.leftFootIndex: const Landmark3D(x: 0.12, y: 0.88, z: -0.10),
      LandmarkIndex.rightFootIndex: Landmark3D(x: rAnkleX - 0.02, y: rAnkleY + 0.04, z: -0.10),
    });
  }

  Map<int, Landmark3D> _buildSingleLegStanceWorld() {
    double env = _cycleEnvelope(
      readySec: 1.0,
      eccentricSec: 0.8,
      holdSec: 10.4,
      concentricSec: 0.8,
    );
    double swayDeg = 2.1 * math.sin(_elapsedSec * 1.4) * env;
    double pelvicDropY = 0.0;
    double ankleVis = 0.95;

    if (_activeInjection == DemoFaultInjection.kneeValgus) {
      env = 1.0;
      pelvicDropY = 0.055; // Trendelenburg pelvic drop > 10°.
    } else if (_activeInjection == DemoFaultInjection.looseClothingOcclusion) {
      env = 1.0;
      ankleVis = 0.42;
    } else if (_activeInjection == DemoFaultInjection.safeRomBreach) {
      env = 1.0;
      swayDeg = 19.6; // Fall sway breach > 18° safe ceiling.
    } else if (_activeInjection == DemoFaultInjection.fastDrop) {
      env = 0.0; // Early foot touchdown.
    }

    final swayRad = swayDeg * math.pi / 180.0;
    final shMidX = 0.50 * math.sin(swayRad);
    final shMidY = -0.50 * math.cos(swayRad);

    final liftMeters = 0.16 * env;

    return _projectToNormalized({
      LandmarkIndex.nose: Landmark3D(x: shMidX, y: shMidY - 0.18, z: -0.03),
      LandmarkIndex.leftShoulder: Landmark3D(x: shMidX + 0.19, y: shMidY, z: 0.0),
      LandmarkIndex.rightShoulder: Landmark3D(x: shMidX - 0.19, y: shMidY, z: 0.0),
      LandmarkIndex.leftElbow: Landmark3D(x: shMidX + 0.28, y: shMidY + 0.24, z: 0.0),
      LandmarkIndex.rightElbow: Landmark3D(x: shMidX - 0.28, y: shMidY + 0.24, z: 0.0),
      LandmarkIndex.leftWrist: Landmark3D(x: shMidX + 0.34, y: shMidY + 0.46, z: 0.0),
      LandmarkIndex.rightWrist: Landmark3D(x: shMidX - 0.34, y: shMidY + 0.46, z: 0.0),
      LandmarkIndex.leftHip: const Landmark3D(x: 0.11, y: 0.0, z: 0.0),
      LandmarkIndex.rightHip: Landmark3D(x: -0.11, y: pelvicDropY, z: 0.0),
      LandmarkIndex.leftKnee: const Landmark3D(x: 0.11, y: 0.42, z: 0.0),
      LandmarkIndex.rightKnee: Landmark3D(
        x: -0.11,
        y: 0.42 - liftMeters * 0.5,
        z: -0.12 * env,
      ),
      LandmarkIndex.leftAnkle: Landmark3D(
        x: 0.11,
        y: 0.84,
        z: 0.0,
        visibility: ankleVis,
      ),
      LandmarkIndex.rightAnkle: Landmark3D(
        x: -0.11,
        y: 0.84 - liftMeters,
        z: 0.04 * env,
        visibility: ankleVis,
      ),
      LandmarkIndex.leftFootIndex: const Landmark3D(x: 0.12, y: 0.88, z: -0.10),
      LandmarkIndex.rightFootIndex: Landmark3D(
        x: -0.12,
        y: 0.88 - liftMeters,
        z: -0.06,
      ),
    });
  }

  /// Maps 3D world meters cleanly into normalized `[0.10..0.90]` screen space
  /// so the Flutter skeleton overlay looks anatomically crisp in Interactive Demo mode.
  Map<int, Landmark3D> _projectToNormalized(
    Map<int, Landmark3D> rawWorld, {
    double screenXOffset = 0.0,
    double screenYOffset = 0.0,
  }) {
    return rawWorld.map((idx, lm) {
      // Scale metric human (~1.65 m tall) nicely into [0.12 .. 0.88] viewport.
      final nx = (0.50 + screenXOffset - lm.x * 0.46).clamp(0.08, 0.92);
      final ny = (0.48 + screenYOffset + lm.y * 0.46).clamp(0.08, 0.92);
      return MapEntry(idx, lm.copyWith(normX: nx, normY: ny));
    });
  }
}
