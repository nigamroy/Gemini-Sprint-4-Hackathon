/// Deterministic kinematic evaluators for all 6 locked clinical protocols.
///
/// Matches docs/SPEC_LOCK.md Section 2 verbatim.
/// Pure Dart only (`dart:math` + `protocol_models.dart`). Zero Flutter UI deps.
library;

import 'dart:math' as math;

import '../core/models/protocol_models.dart';
import 'imu_deskew.dart';
import 'pose_landmark.dart';

/// Per-frame biomechanical measurements for the active protocol.
class ProtocolMetrics {
  const ProtocolMetrics({
    required this.primaryAngleDeg,
    required this.naive2dAngleDeg,
    required this.valgusOrPrimaryDevDeg,
    required this.trunkLeanDeg,
    required this.lrAsymmetryDeg,
    required this.depthProgress,
    required this.isInNeutralZone,
    required this.isBeyondMovementStart,
    required this.isInTargetBand,
    required this.isInTargetBandWithHysteresis,
    required this.isPainRomExceeded,
    required this.isPrimaryAlignmentFault,
    required this.isPosturalFault,
    required this.primaryFaultCueKey,
    required this.posturalFaultCueKey,
    required this.painRomLandmarks,
    required this.primaryFaultLandmarks,
    required this.posturalFaultLandmarks,
    required this.tempoFaultLandmarks,
    this.isBalanceHoldProtocol = false,
    this.isFootElevated = false,
    this.isFootEarlyTouchdown = false,
  });

  final double primaryAngleDeg;
  final double naive2dAngleDeg;
  final double valgusOrPrimaryDevDeg;
  final double trunkLeanDeg;
  final double lrAsymmetryDeg;
  final double depthProgress;

  final bool isInNeutralZone;
  final bool isBeyondMovementStart;
  final bool isInTargetBand;
  final bool isInTargetBandWithHysteresis;

  final bool isPainRomExceeded;
  final bool isPrimaryAlignmentFault;
  final bool isPosturalFault;

  final String primaryFaultCueKey;
  final String posturalFaultCueKey;

  final Set<int> painRomLandmarks;
  final Set<int> primaryFaultLandmarks;
  final Set<int> posturalFaultLandmarks;
  final Set<int> tempoFaultLandmarks;

  final bool isBalanceHoldProtocol;
  final bool isFootElevated;
  final bool isFootEarlyTouchdown;
}

/// Evaluates gravity-deskewed 3D landmarks against one of the 6 locked protocols.
class ProtocolEvaluator {
  ProtocolEvaluator._();

  static const double _radToDeg = 180.0 / math.pi;

  /// Evaluates a single frame for [protocol], honoring clinician overrides in
  /// [targetRomMinDeg], [targetRomMaxDeg], and [safeRomCeilingDeg].
  static ProtocolMetrics evaluate({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> worldLandmarks,
    required Map<int, Landmark3D> rawCameraLandmarks,
    required double targetRomMinDeg,
    required double targetRomMaxDeg,
    required double safeRomCeilingDeg,
  }) {
    switch (protocol.protocolId) {
      case 'mini_box_squat':
        return _evalMiniBoxSquat(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMin: targetRomMinDeg,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
      case 'terminal_knee_extension':
        return _evalTerminalKneeExtension(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMin: targetRomMinDeg,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
      case 'shoulder_abduction':
        return _evalShoulderAbduction(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMin: targetRomMinDeg,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
      case 'glute_bridge':
        return _evalGluteBridge(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMin: targetRomMinDeg,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
      case 'standing_hip_abduction':
        return _evalStandingHipAbduction(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMin: targetRomMinDeg,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
      case 'single_leg_stance':
        return _evalSingleLegStance(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
      default:
        return _evalMiniBoxSquat(
          protocol: protocol,
          w: worldLandmarks,
          r: rawCameraLandmarks,
          targetMin: targetRomMinDeg,
          targetMax: targetRomMaxDeg,
          safeCeiling: safeRomCeilingDeg,
        );
    }
  }

  /// Protocol 1: Mini / Box Squat (45–90°) — Post-ACL & Knee OA.
  static ProtocolMetrics _evalMiniBoxSquat({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> w,
    required Map<int, Landmark3D> r,
    required double targetMin,
    required double targetMax,
    required double safeCeiling,
  }) {
    final lShoulder = w[LandmarkIndex.leftShoulder]!;
    final rShoulder = w[LandmarkIndex.rightShoulder]!;
    final lHip = w[LandmarkIndex.leftHip]!;
    final rHip = w[LandmarkIndex.rightHip]!;
    final lKnee = w[LandmarkIndex.leftKnee]!;
    final rKnee = w[LandmarkIndex.rightKnee]!;
    final lAnkle = w[LandmarkIndex.leftAnkle]!;
    final rAnkle = w[LandmarkIndex.rightAnkle]!;

    final leftFlex = (180.0 - ImuDeskew.angleDegrees(lHip, lKnee, lAnkle))
        .clamp(0.0, 160.0);
    final rightFlex = (180.0 - ImuDeskew.angleDegrees(rHip, rKnee, rAnkle))
        .clamp(0.0, 160.0);
    final primaryAngle = (leftFlex + rightFlex) * 0.5;
    final asymmetry = (leftFlex - rightFlex).abs();

    final rawLeftFlex = (180.0 -
            ImuDeskew.naive2dAngleDegrees(
              r[LandmarkIndex.leftHip]!,
              r[LandmarkIndex.leftKnee]!,
              r[LandmarkIndex.leftAnkle]!,
            ))
        .clamp(0.0, 160.0);
    final rawRightFlex = (180.0 -
            ImuDeskew.naive2dAngleDegrees(
              r[LandmarkIndex.rightHip]!,
              r[LandmarkIndex.rightKnee]!,
              r[LandmarkIndex.rightAnkle]!,
            ))
        .clamp(0.0, 160.0);
    final naive2d = (rawLeftFlex + rawRightFlex) * 0.5;

    final leftValgus = ImuDeskew.kneeValgusDeg(
      hip: lHip,
      knee: lKnee,
      ankle: lAnkle,
      leftHip: lHip,
      rightHip: rHip,
      isLeftLeg: true,
    );
    final rightValgus = ImuDeskew.kneeValgusDeg(
      hip: rHip,
      knee: rKnee,
      ankle: rAnkle,
      leftHip: lHip,
      rightHip: rHip,
      isLeftLeg: false,
    );
    final maxValgus = math.max(leftValgus, rightValgus);
    final isLeftDominantValgus = leftValgus >= rightValgus;

    final hipMid = Landmark3D.midpoint(lHip, rHip);
    final shoulderMid = Landmark3D.midpoint(lShoulder, rShoulder);
    final trunkLean = ImuDeskew.angleFromVerticalDeg(hipMid, shoulderMid);

    final depthProgress =
        ((primaryAngle - 10.0) / math.max(10.0, targetMax - 10.0))
            .clamp(0.0, 1.0);

    return ProtocolMetrics(
      primaryAngleDeg: primaryAngle,
      naive2dAngleDeg: naive2d,
      valgusOrPrimaryDevDeg: maxValgus,
      trunkLeanDeg: trunkLean,
      lrAsymmetryDeg: asymmetry,
      depthProgress: depthProgress,
      isInNeutralZone: primaryAngle <= 20.0,
      isBeyondMovementStart: primaryAngle >= 22.0,
      isInTargetBand: primaryAngle >= targetMin,
      isInTargetBandWithHysteresis: primaryAngle >= targetMin - 3.0,
      isPainRomExceeded: primaryAngle > safeCeiling,
      isPrimaryAlignmentFault: maxValgus > protocol.primaryFaultThresholdDeg,
      isPosturalFault: trunkLean > protocol.posturalFaultThresholdDeg,
      primaryFaultCueKey:
          isLeftDominantValgus ? 'KNEE_VALGUS_LEFT' : 'KNEE_VALGUS_RIGHT',
      posturalFaultCueKey: 'TRUNK_LEAN',
      painRomLandmarks: const {LandmarkIndex.leftKnee, LandmarkIndex.rightKnee},
      primaryFaultLandmarks: isLeftDominantValgus
          ? const {LandmarkIndex.leftKnee}
          : const {LandmarkIndex.rightKnee},
      posturalFaultLandmarks: const {
        LandmarkIndex.leftShoulder,
        LandmarkIndex.rightShoulder,
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      tempoFaultLandmarks: const {
        LandmarkIndex.leftKnee,
        LandmarkIndex.rightKnee,
      },
    );
  }

  /// Protocol 2: Terminal Knee Extension — Total Knee Replacement.
  static ProtocolMetrics _evalTerminalKneeExtension({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> w,
    required Map<int, Landmark3D> r,
    required double targetMin,
    required double targetMax,
    required double safeCeiling,
  }) {
    final lHip = w[LandmarkIndex.leftHip]!;
    final rHip = w[LandmarkIndex.rightHip]!;
    final lKnee = w[LandmarkIndex.leftKnee]!;
    final rKnee = w[LandmarkIndex.rightKnee]!;
    final lAnkle = w[LandmarkIndex.leftAnkle]!;
    final rAnkle = w[LandmarkIndex.rightAnkle]!;

    final leftExt = _signedKneeExtensionDeg(lHip, lKnee, lAnkle);
    final rightExt = _signedKneeExtensionDeg(rHip, rKnee, rAnkle);
    final primaryAngle = math.max(leftExt, rightExt);
    final isLeftActive = leftExt >= rightExt;

    final rawLeftExt = ImuDeskew.naive2dAngleDegrees(
      r[LandmarkIndex.leftHip]!,
      r[LandmarkIndex.leftKnee]!,
      r[LandmarkIndex.leftAnkle]!,
    );
    final rawRightExt = ImuDeskew.naive2dAngleDegrees(
      r[LandmarkIndex.rightHip]!,
      r[LandmarkIndex.rightKnee]!,
      r[LandmarkIndex.rightAnkle]!,
    );
    final naive2d = math.max(rawLeftExt, rawRightExt);

    final pelvisTilt = ImuDeskew.horizontalTiltDeg(lHip, rHip);
    double trunkSway = pelvisTilt;
    final lShoulder = w[LandmarkIndex.leftShoulder];
    final rShoulder = w[LandmarkIndex.rightShoulder];
    if (lShoulder != null && rShoulder != null) {
      final hipMid = Landmark3D.midpoint(lHip, rHip);
      final shoulderMid = Landmark3D.midpoint(lShoulder, rShoulder);
      trunkSway = math.max(
        pelvisTilt,
        ImuDeskew.angleFromVerticalDeg(hipMid, shoulderMid),
      );
    }

    // If seated unilaterally (non-working leg resting at ~90°), report pelvic
    // symmetry rather than resting-vs-active leg angle difference.
    final bilateralDiff = (leftExt - rightExt).abs();
    final asymmetry = bilateralDiff <= 25.0 ? bilateralDiff : pelvisTilt;

    final depthProgress =
        ((primaryAngle - 135.0) / math.max(10.0, targetMax - 135.0))
            .clamp(0.0, 1.0);

    final activeKnee =
        isLeftActive ? LandmarkIndex.leftKnee : LandmarkIndex.rightKnee;

    return ProtocolMetrics(
      primaryAngleDeg: primaryAngle,
      naive2dAngleDeg: naive2d,
      valgusOrPrimaryDevDeg: pelvisTilt,
      trunkLeanDeg: trunkSway,
      lrAsymmetryDeg: asymmetry,
      depthProgress: depthProgress,
      isInNeutralZone: primaryAngle <= 152.0,
      isBeyondMovementStart: primaryAngle >= 154.0,
      isInTargetBand: primaryAngle >= targetMin,
      isInTargetBandWithHysteresis: primaryAngle >= targetMin - 3.0,
      isPainRomExceeded: primaryAngle > safeCeiling,
      // Lockout bounce (>6° during ISO_HOLD) is checked by the FSM hold tracker.
      isPrimaryAlignmentFault: false,
      isPosturalFault: trunkSway > protocol.posturalFaultThresholdDeg,
      primaryFaultCueKey: 'FAST_DROP',
      posturalFaultCueKey: 'TRUNK_LEAN',
      painRomLandmarks: {activeKnee},
      primaryFaultLandmarks: {activeKnee},
      posturalFaultLandmarks: const {
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      tempoFaultLandmarks: {activeKnee},
    );
  }

  /// Protocol 3: Shoulder Abduction — Frozen Shoulder.
  static ProtocolMetrics _evalShoulderAbduction({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> w,
    required Map<int, Landmark3D> r,
    required double targetMin,
    required double targetMax,
    required double safeCeiling,
  }) {
    final lShoulder = w[LandmarkIndex.leftShoulder]!;
    final rShoulder = w[LandmarkIndex.rightShoulder]!;
    final lElbow = w[LandmarkIndex.leftElbow]!;
    final rElbow = w[LandmarkIndex.rightElbow]!;
    final lHip = w[LandmarkIndex.leftHip]!;
    final rHip = w[LandmarkIndex.rightHip]!;

    final leftAbd = ImuDeskew.angleDegrees(lHip, lShoulder, lElbow);
    final rightAbd = ImuDeskew.angleDegrees(rHip, rShoulder, rElbow);
    final primaryAngle = math.max(leftAbd, rightAbd);
    final isLeftActive = leftAbd >= rightAbd;

    final rawLeftAbd = ImuDeskew.naive2dAngleDegrees(
      r[LandmarkIndex.leftHip]!,
      r[LandmarkIndex.leftShoulder]!,
      r[LandmarkIndex.leftElbow]!,
    );
    final rawRightAbd = ImuDeskew.naive2dAngleDegrees(
      r[LandmarkIndex.rightHip]!,
      r[LandmarkIndex.rightShoulder]!,
      r[LandmarkIndex.rightElbow]!,
    );
    final naive2d = math.max(rawLeftAbd, rawRightAbd);

    final trapShrugDeg = ImuDeskew.horizontalTiltDeg(lShoulder, rShoulder);

    final hipMid = Landmark3D.midpoint(lHip, rHip);
    final shoulderMid = Landmark3D.midpoint(lShoulder, rShoulder);
    final trunkLean = ImuDeskew.angleFromVerticalDeg(hipMid, shoulderMid);

    final bothLifted = leftAbd > 25.0 && rightAbd > 25.0;
    final asymmetry = bothLifted ? (leftAbd - rightAbd).abs() : trapShrugDeg;

    final depthProgress =
        ((primaryAngle - 15.0) / math.max(10.0, targetMax - 15.0))
            .clamp(0.0, 1.0);

    final activeArmLandmarks = isLeftActive
        ? const {LandmarkIndex.leftShoulder, LandmarkIndex.leftElbow}
        : const {LandmarkIndex.rightShoulder, LandmarkIndex.rightElbow};

    return ProtocolMetrics(
      primaryAngleDeg: primaryAngle,
      naive2dAngleDeg: naive2d,
      valgusOrPrimaryDevDeg: trapShrugDeg,
      trunkLeanDeg: trunkLean,
      lrAsymmetryDeg: asymmetry,
      depthProgress: depthProgress,
      isInNeutralZone: primaryAngle <= 25.0,
      isBeyondMovementStart: primaryAngle >= 28.0,
      isInTargetBand: primaryAngle >= targetMin,
      isInTargetBandWithHysteresis: primaryAngle >= targetMin - 3.0,
      isPainRomExceeded: primaryAngle > safeCeiling,
      isPrimaryAlignmentFault: trapShrugDeg > protocol.primaryFaultThresholdDeg,
      isPosturalFault: trunkLean > protocol.posturalFaultThresholdDeg,
      primaryFaultCueKey: 'TRAP_SHRUG',
      posturalFaultCueKey: 'TRUNK_LEAN',
      painRomLandmarks: activeArmLandmarks,
      primaryFaultLandmarks: const {
        LandmarkIndex.leftShoulder,
        LandmarkIndex.rightShoulder,
      },
      posturalFaultLandmarks: const {
        LandmarkIndex.leftShoulder,
        LandmarkIndex.rightShoulder,
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      tempoFaultLandmarks: activeArmLandmarks,
    );
  }

  /// Protocol 4: Glute Bridge — Lower-Back Rehab.
  static ProtocolMetrics _evalGluteBridge({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> w,
    required Map<int, Landmark3D> r,
    required double targetMin,
    required double targetMax,
    required double safeCeiling,
  }) {
    final lShoulder = w[LandmarkIndex.leftShoulder]!;
    final rShoulder = w[LandmarkIndex.rightShoulder]!;
    final lHip = w[LandmarkIndex.leftHip]!;
    final rHip = w[LandmarkIndex.rightHip]!;
    final lKnee = w[LandmarkIndex.leftKnee]!;
    final rKnee = w[LandmarkIndex.rightKnee]!;

    final leftHipExt = _signedBridgeHipExtDeg(lShoulder, lHip, lKnee);
    final rightHipExt = _signedBridgeHipExtDeg(rShoulder, rHip, rKnee);
    final primaryAngle = (leftHipExt + rightHipExt) * 0.5;
    final asymmetry = (leftHipExt - rightHipExt).abs();

    final rawLeftExt = ImuDeskew.naive2dAngleDegrees(
      r[LandmarkIndex.leftShoulder]!,
      r[LandmarkIndex.leftHip]!,
      r[LandmarkIndex.leftKnee]!,
    );
    final rawRightExt = ImuDeskew.naive2dAngleDegrees(
      r[LandmarkIndex.rightShoulder]!,
      r[LandmarkIndex.rightHip]!,
      r[LandmarkIndex.rightKnee]!,
    );
    final naive2d = (rawLeftExt + rawRightExt) * 0.5;

    final pelvicSagDeg = ImuDeskew.horizontalTiltDeg(lHip, rHip);
    // Lumbar flare excess above optimal straight shoulder-hip-knee bridge (~173°).
    final lumbarArchDeg = math.max(0.0, primaryAngle - 173.0);

    final depthProgress =
        ((primaryAngle - 125.0) / math.max(10.0, targetMax - 125.0))
            .clamp(0.0, 1.0);

    return ProtocolMetrics(
      primaryAngleDeg: primaryAngle,
      naive2dAngleDeg: naive2d,
      valgusOrPrimaryDevDeg: pelvicSagDeg,
      trunkLeanDeg: lumbarArchDeg,
      lrAsymmetryDeg: asymmetry,
      depthProgress: depthProgress,
      isInNeutralZone: primaryAngle <= 145.0,
      isBeyondMovementStart: primaryAngle >= 148.0,
      isInTargetBand: primaryAngle >= targetMin,
      isInTargetBandWithHysteresis: primaryAngle >= targetMin - 3.0,
      isPainRomExceeded: primaryAngle > safeCeiling,
      isPrimaryAlignmentFault:
          pelvicSagDeg > protocol.primaryFaultThresholdDeg,
      isPosturalFault: lumbarArchDeg > protocol.posturalFaultThresholdDeg,
      primaryFaultCueKey: 'LUMBAR_ARCH',
      posturalFaultCueKey: 'LUMBAR_ARCH',
      painRomLandmarks: const {LandmarkIndex.leftHip, LandmarkIndex.rightHip},
      primaryFaultLandmarks: const {
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      posturalFaultLandmarks: const {
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      tempoFaultLandmarks: const {
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
    );
  }

  /// Protocol 5: Standing Hip Abduction — Hip Recovery.
  static ProtocolMetrics _evalStandingHipAbduction({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> w,
    required Map<int, Landmark3D> r,
    required double targetMin,
    required double targetMax,
    required double safeCeiling,
  }) {
    final lShoulder = w[LandmarkIndex.leftShoulder]!;
    final rShoulder = w[LandmarkIndex.rightShoulder]!;
    final lHip = w[LandmarkIndex.leftHip]!;
    final rHip = w[LandmarkIndex.rightHip]!;
    final lAnkle = w[LandmarkIndex.leftAnkle]!;
    final rAnkle = w[LandmarkIndex.rightAnkle]!;

    // Pelvic lateral axis from leftHip -> rightHip in gravity XZ plane
    // (invariant to 30° diagonal camera stance).
    var ux = rHip.x - lHip.x;
    var uz = rHip.z - lHip.z;
    final uLen = math.sqrt(ux * ux + uz * uz);
    if (uLen > 1e-6) {
      ux /= uLen;
      uz /= uLen;
    } else {
      ux = 1.0;
      uz = 0.0;
    }

    // Signed outward abduction only:
    // - Left leg abducts outward in direction `-u` (away from rightHip).
    // - Right leg abducts outward in direction `+u` (away from leftHip).
    // Prevents accidental inward leg crossing (adduction) from counting as a rep.
    final leftOutward = math.max(
      0.0,
      -((lAnkle.x - lHip.x) * ux + (lAnkle.z - lHip.z) * uz),
    );
    final leftVert = math.max((lAnkle.y - lHip.y).abs(), 1e-4);
    final leftAbd = math.atan2(leftOutward, leftVert) * _radToDeg;

    final rightOutward = math.max(
      0.0,
      (rAnkle.x - rHip.x) * ux + (rAnkle.z - rHip.z) * uz,
    );
    final rightVert = math.max((rAnkle.y - rHip.y).abs(), 1e-4);
    final rightAbd = math.atan2(rightOutward, rightVert) * _radToDeg;

    final primaryAngle = math.max(leftAbd, rightAbd);

    final rawLeftAbd = ImuDeskew.naive2dAngleFromVerticalDeg(
      r[LandmarkIndex.leftHip]!,
      r[LandmarkIndex.leftAnkle]!,
    );
    final rawRightAbd = ImuDeskew.naive2dAngleFromVerticalDeg(
      r[LandmarkIndex.rightHip]!,
      r[LandmarkIndex.rightAnkle]!,
    );
    final naive2d = math.max(rawLeftAbd, rawRightAbd);

    final pelvicHikeDeg = ImuDeskew.horizontalTiltDeg(lHip, rHip);
    final hipMid = Landmark3D.midpoint(lHip, rHip);
    final shoulderMid = Landmark3D.midpoint(lShoulder, rShoulder);
    final trunkLean = ImuDeskew.angleFromVerticalDeg(hipMid, shoulderMid);

    final depthProgress =
        ((primaryAngle - 5.0) / math.max(10.0, targetMax - 5.0))
            .clamp(0.0, 1.0);

    return ProtocolMetrics(
      primaryAngleDeg: primaryAngle,
      naive2dAngleDeg: naive2d,
      valgusOrPrimaryDevDeg: pelvicHikeDeg,
      trunkLeanDeg: trunkLean,
      lrAsymmetryDeg: pelvicHikeDeg,
      depthProgress: depthProgress,
      isInNeutralZone: primaryAngle <= 10.0,
      isBeyondMovementStart: primaryAngle >= 12.0,
      isInTargetBand: primaryAngle >= targetMin,
      isInTargetBandWithHysteresis: primaryAngle >= targetMin - 2.5,
      isPainRomExceeded: primaryAngle > safeCeiling,
      isPrimaryAlignmentFault:
          pelvicHikeDeg > protocol.primaryFaultThresholdDeg,
      isPosturalFault: trunkLean > protocol.posturalFaultThresholdDeg,
      primaryFaultCueKey: 'TRUNK_LEAN',
      posturalFaultCueKey: 'TRUNK_LEAN',
      painRomLandmarks: const {LandmarkIndex.leftHip, LandmarkIndex.rightHip},
      primaryFaultLandmarks: const {
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      posturalFaultLandmarks: const {
        LandmarkIndex.leftShoulder,
        LandmarkIndex.rightShoulder,
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      tempoFaultLandmarks: const {
        LandmarkIndex.leftKnee,
        LandmarkIndex.rightKnee,
        LandmarkIndex.leftAnkle,
        LandmarkIndex.rightAnkle,
      },
    );
  }

  /// Protocol 6: Single-Leg Stance — Ankle Sprain & Elderly Fall Prevention.
  static ProtocolMetrics _evalSingleLegStance({
    required ExerciseProtocol protocol,
    required Map<int, Landmark3D> w,
    required Map<int, Landmark3D> r,
    required double targetMax,
    required double safeCeiling,
  }) {
    final lShoulder = w[LandmarkIndex.leftShoulder]!;
    final rShoulder = w[LandmarkIndex.rightShoulder]!;
    final lHip = w[LandmarkIndex.leftHip]!;
    final rHip = w[LandmarkIndex.rightHip]!;
    final lAnkle = w[LandmarkIndex.leftAnkle]!;
    final rAnkle = w[LandmarkIndex.rightAnkle]!;

    final hipMid = Landmark3D.midpoint(lHip, rHip);
    final shoulderMid = Landmark3D.midpoint(lShoulder, rShoulder);
    final swayDeg = ImuDeskew.angleFromVerticalDeg(hipMid, shoulderMid);

    final rawHipMid = Landmark3D.midpoint(
      r[LandmarkIndex.leftHip]!,
      r[LandmarkIndex.rightHip]!,
    );
    final rawShoulderMid = Landmark3D.midpoint(
      r[LandmarkIndex.leftShoulder]!,
      r[LandmarkIndex.rightShoulder]!,
    );
    final naive2d =
        ImuDeskew.naive2dAngleFromVerticalDeg(rawHipMid, rawShoulderMid);

    final pelvicDropDeg = ImuDeskew.horizontalTiltDeg(lHip, rHip);
    final ankleDeltaY = (lAnkle.y - rAnkle.y).abs();

    final isFootLifted = ankleDeltaY >= 0.08;
    final isFootLifting = ankleDeltaY >= 0.05;
    final isOnBothFeet = ankleDeltaY < 0.045;

    // Stability score in [0..1] (FSM overrides depthProgress with hold ratio during ISO_HOLD).
    final stability =
        (1.0 - (swayDeg / math.max(1.0, targetMax * 2.0))).clamp(0.0, 1.0);

    return ProtocolMetrics(
      primaryAngleDeg: swayDeg,
      naive2dAngleDeg: naive2d,
      valgusOrPrimaryDevDeg: pelvicDropDeg,
      trunkLeanDeg: swayDeg,
      lrAsymmetryDeg: pelvicDropDeg,
      depthProgress: isFootLifted ? stability : 0.0,
      isInNeutralZone: isOnBothFeet,
      isBeyondMovementStart: isFootLifting,
      isInTargetBand: isFootLifted && swayDeg <= safeCeiling,
      isInTargetBandWithHysteresis:
          ankleDeltaY >= 0.06 && swayDeg <= safeCeiling,
      isPainRomExceeded: swayDeg > safeCeiling,
      isPrimaryAlignmentFault:
          pelvicDropDeg > protocol.primaryFaultThresholdDeg,
      isPosturalFault: swayDeg > protocol.posturalFaultThresholdDeg,
      primaryFaultCueKey: 'TRUNK_LEAN',
      posturalFaultCueKey: 'TRUNK_LEAN',
      painRomLandmarks: const {
        LandmarkIndex.leftShoulder,
        LandmarkIndex.rightShoulder,
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      primaryFaultLandmarks: const {
        LandmarkIndex.leftHip,
        LandmarkIndex.rightHip,
      },
      posturalFaultLandmarks: const {
        LandmarkIndex.leftShoulder,
        LandmarkIndex.rightShoulder,
      },
      tempoFaultLandmarks: const {
        LandmarkIndex.leftAnkle,
        LandmarkIndex.rightAnkle,
      },
      isBalanceHoldProtocol: true,
      isFootElevated: isFootLifted,
      isFootEarlyTouchdown: isOnBothFeet,
    );
  }

  /// Computes signed knee extension angle (`<= 180°` flexed/straight,
  /// `> 180°` if knee hyperextends inferiorly below the hip-ankle line in seated TKE).
  static double _signedKneeExtensionDeg(
    Landmark3D hip,
    Landmark3D knee,
    Landmark3D ankle,
  ) {
    final theta = ImuDeskew.angleDegrees(hip, knee, ankle);
    final dx = ankle.x - hip.x;
    final dz = ankle.z - hip.z;
    final horizLenSq = dx * dx + dz * dz;
    if (horizLenSq < 0.0225) {
      return theta;
    }
    final t = (((knee.x - hip.x) * dx + (knee.z - hip.z) * dz) / horizLenSq)
        .clamp(0.0, 1.0);
    final lineY = hip.y + t * (ankle.y - hip.y);
    // In Y-down seated TKE, knee hyperextension dips below the hip-ankle chord.
    if (knee.y > lineY + 0.012 && theta > 165.0) {
      return 360.0 - theta;
    }
    return theta;
  }

  /// Computes signed glute-bridge hip extension (`~125°` supine floor,
  /// `170°–180°` straight bridge, `> 180°` lumbar hyperextension over-arch).
  static double _signedBridgeHipExtDeg(
    Landmark3D shoulder,
    Landmark3D hip,
    Landmark3D knee,
  ) {
    final theta = ImuDeskew.angleDegrees(shoulder, hip, knee);
    final dx = knee.x - shoulder.x;
    final dz = knee.z - shoulder.z;
    final horizLenSq = dx * dx + dz * dz;
    if (horizLenSq < 0.04) {
      return theta;
    }
    final t =
        (((hip.x - shoulder.x) * dx + (hip.z - shoulder.z) * dz) / horizLenSq)
            .clamp(0.0, 1.0);
    final lineY = shoulder.y + t * (knee.y - shoulder.y);
    // In Y-down coordinates, floor is larger Y; arching above straight line gives smaller Y.
    if (hip.y < lineY - 0.008 && theta > 165.0) {
      return 360.0 - theta;
    }
    return theta;
  }
}
