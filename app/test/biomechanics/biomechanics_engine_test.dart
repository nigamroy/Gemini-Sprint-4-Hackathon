import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physiomirror/biomechanics/biomechanics.dart';
import 'package:physiomirror/core/i18n/clinical_cues.dart';
import 'package:physiomirror/core/models/protocol_models.dart';
import 'package:physiomirror/pose/pose_stream_service.dart';

/// Builds a synthetic 3D world pose tilted into camera space by [pitchDeg] & [rollDeg].
PoseFrame _makeFrame({
  required DateTime ts,
  required Map<int, Landmark3D> worldLandmarks,
  double pitchDeg = 17.4,
  double rollDeg = 0.4,
}) {
  final cam = worldLandmarks.map(
    (idx, lm) => MapEntry(
      idx,
      ImuDeskew.tiltPointForSimulation(
        lm,
        pitchDeg: pitchDeg,
        rollDeg: rollDeg,
      ),
    ),
  );
  return PoseFrame(timestamp: ts, landmarks: cam, isLiveCamera: false);
}

/// Generates exact gravity-aligned 3D squat geometry for [flexDeg], optional
/// [leftValgusMeters], [trunkLeanDeg], and [leftKneeVis].
Map<int, Landmark3D> _squatWorld({
  required double flexDeg,
  double leftValgusMeters = 0.0,
  double trunkLeanDeg = 4.0,
  double leftKneeVis = 0.95,
}) {
  final halfRad = (flexDeg * 0.5) * math.pi / 180.0;
  const seg = 0.42;
  final kneeY = seg * math.cos(halfRad);
  final kneeZ = -seg * math.sin(halfRad);
  final ankleY = 2.0 * kneeY;

  final leanRad = trunkLeanDeg * math.pi / 180.0;
  final shY = -0.50 * math.cos(leanRad);
  final shZ = -0.50 * math.sin(leanRad);

  const hipX = 0.11;
  return {
    LandmarkIndex.leftShoulder: Landmark3D(x: 0.19, y: shY, z: shZ),
    LandmarkIndex.rightShoulder: Landmark3D(x: -0.19, y: shY, z: shZ),
    LandmarkIndex.leftHip: const Landmark3D(x: hipX, y: 0.0, z: 0.0),
    LandmarkIndex.rightHip: const Landmark3D(x: -hipX, y: 0.0, z: 0.0),
    LandmarkIndex.leftKnee: Landmark3D(
      x: hipX - leftValgusMeters,
      y: kneeY,
      z: kneeZ,
      visibility: leftKneeVis,
    ),
    LandmarkIndex.rightKnee: Landmark3D(x: -hipX, y: kneeY, z: kneeZ),
    LandmarkIndex.leftAnkle: Landmark3D(x: hipX, y: ankleY, z: 0.0),
    LandmarkIndex.rightAnkle: Landmark3D(x: -hipX, y: ankleY, z: 0.0),
    LandmarkIndex.leftFootIndex: Landmark3D(x: hipX, y: ankleY + 0.04, z: -0.10),
    LandmarkIndex.rightFootIndex: Landmark3D(x: -hipX, y: ankleY + 0.04, z: -0.10),
  };
}

Map<int, Landmark3D> _tkeWorld({required double extDeg}) {
  final bendRad = (180.0 - extDeg) * math.pi / 180.0;
  const seg = 0.42;
  final ankleX = seg + seg * math.cos(bendRad);
  final ankleY = seg * math.sin(bendRad);
  return {
    LandmarkIndex.leftShoulder: const Landmark3D(x: 0.0, y: -0.48, z: 0.08),
    LandmarkIndex.rightShoulder: const Landmark3D(x: 0.0, y: -0.48, z: -0.08),
    LandmarkIndex.leftHip: const Landmark3D(x: 0.0, y: 0.0, z: 0.08),
    LandmarkIndex.rightHip: const Landmark3D(x: 0.0, y: 0.0, z: -0.08),
    LandmarkIndex.leftKnee: const Landmark3D(x: seg, y: 0.0, z: 0.08),
    LandmarkIndex.rightKnee: const Landmark3D(x: seg, y: 0.0, z: -0.08),
    LandmarkIndex.leftAnkle: Landmark3D(x: ankleX, y: ankleY, z: 0.08),
    LandmarkIndex.rightAnkle: Landmark3D(x: ankleX, y: ankleY, z: -0.08),
  };
}

Map<int, Landmark3D> _shoulderAbdWorld({required double abdDeg}) {
  final rad = abdDeg * math.pi / 180.0;
  const rShX = -0.19;
  const rShY = -0.50;
  return {
    LandmarkIndex.leftShoulder: const Landmark3D(x: 0.19, y: -0.50, z: 0.0),
    LandmarkIndex.rightShoulder: const Landmark3D(x: rShX, y: rShY, z: 0.0),
    LandmarkIndex.leftElbow: const Landmark3D(x: 0.22, y: -0.22, z: 0.0),
    LandmarkIndex.rightElbow: Landmark3D(
      x: rShX - 0.28 * math.sin(rad),
      y: rShY + 0.28 * math.cos(rad),
      z: 0.0,
    ),
    LandmarkIndex.leftWrist: const Landmark3D(x: 0.24, y: 0.04, z: 0.0),
    LandmarkIndex.rightWrist: Landmark3D(
      x: rShX - 0.54 * math.sin(rad),
      y: rShY + 0.54 * math.cos(rad),
      z: 0.0,
    ),
    LandmarkIndex.leftHip: const Landmark3D(x: 0.11, y: 0.0, z: 0.0),
    LandmarkIndex.rightHip: const Landmark3D(x: -0.11, y: 0.0, z: 0.0),
  };
}

Map<int, Landmark3D> _gluteBridgeWorld({required double hipY}) {
  return {
    LandmarkIndex.leftShoulder: const Landmark3D(x: -0.42, y: 0.28, z: 0.10),
    LandmarkIndex.rightShoulder: const Landmark3D(x: -0.42, y: 0.28, z: -0.10),
    LandmarkIndex.leftHip: Landmark3D(x: 0.0, y: hipY, z: 0.10),
    LandmarkIndex.rightHip: Landmark3D(x: 0.0, y: hipY, z: -0.10),
    LandmarkIndex.leftKnee: const Landmark3D(x: 0.36, y: 0.02, z: 0.10),
    LandmarkIndex.rightKnee: const Landmark3D(x: 0.36, y: 0.02, z: -0.10),
    LandmarkIndex.leftAnkle: const Landmark3D(x: 0.50, y: 0.30, z: 0.10),
    LandmarkIndex.rightAnkle: const Landmark3D(x: 0.50, y: 0.30, z: -0.10),
  };
}

Map<int, Landmark3D> _standingHipAbdWorld({required double abdDeg}) {
  final rad = abdDeg * math.pi / 180.0;
  return {
    LandmarkIndex.leftShoulder: const Landmark3D(x: 0.19, y: -0.50, z: 0.0),
    LandmarkIndex.rightShoulder: const Landmark3D(x: -0.19, y: -0.50, z: 0.0),
    LandmarkIndex.leftHip: const Landmark3D(x: 0.11, y: 0.0, z: 0.0),
    LandmarkIndex.rightHip: const Landmark3D(x: -0.11, y: 0.0, z: 0.0),
    LandmarkIndex.leftKnee: const Landmark3D(x: 0.11, y: 0.42, z: 0.0),
    LandmarkIndex.rightKnee: Landmark3D(
      x: -0.11 - 0.42 * math.sin(rad),
      y: 0.42 * math.cos(rad),
      z: 0.0,
    ),
    LandmarkIndex.leftAnkle: const Landmark3D(x: 0.11, y: 0.84, z: 0.0),
    LandmarkIndex.rightAnkle: Landmark3D(
      x: -0.11 - 0.84 * math.sin(rad),
      y: 0.84 * math.cos(rad),
      z: 0.0,
    ),
  };
}

Map<int, Landmark3D> _singleLegStanceWorld({
  required double liftMeters,
  double swayDeg = 2.0,
}) {
  final rad = swayDeg * math.pi / 180.0;
  final shX = 0.50 * math.sin(rad);
  final shY = -0.50 * math.cos(rad);
  return {
    LandmarkIndex.leftShoulder: Landmark3D(x: shX + 0.19, y: shY, z: 0.0),
    LandmarkIndex.rightShoulder: Landmark3D(x: shX - 0.19, y: shY, z: 0.0),
    LandmarkIndex.leftHip: const Landmark3D(x: 0.11, y: 0.0, z: 0.0),
    LandmarkIndex.rightHip: const Landmark3D(x: -0.11, y: 0.0, z: 0.0),
    LandmarkIndex.leftKnee: const Landmark3D(x: 0.11, y: 0.42, z: 0.0),
    LandmarkIndex.rightKnee: Landmark3D(
      x: -0.11,
      y: 0.42 - liftMeters * 0.5,
      z: -0.08 * (liftMeters > 0 ? 1.0 : 0.0),
    ),
    LandmarkIndex.leftAnkle: const Landmark3D(x: 0.11, y: 0.84, z: 0.0),
    LandmarkIndex.rightAnkle: Landmark3D(
      x: -0.11,
      y: 0.84 - liftMeters,
      z: 0.0,
    ),
  };
}

List<double> _ramp(double from, double to, int steps) {
  return List<double>.generate(
    steps,
    (i) => from + (to - from) * ((i + 1) / steps),
  );
}

void main() {
  group('ImuDeskew 3D Gravity Alignment Accuracy (0°–20° Pitch)', () {
    test('recovers ground-truth 3D knee flexion & vertical torso within < 0.5° across 0°, 5°, 10°, 15°, 18°, 20°', () {
      const groundTruthFlexDeg = 72.0;
      const groundTruthLeanDeg = 6.0;
      final worldPose = _squatWorld(
        flexDeg: groundTruthFlexDeg,
        trunkLeanDeg: groundTruthLeanDeg,
      );

      for (final pitchDeg in const [0.0, 5.0, 10.0, 15.0, 18.0, 20.0]) {
        const rollDeg = 2.5;
        final tilted = worldPose.map(
          (k, v) => MapEntry(
            k,
            ImuDeskew.tiltPointForSimulation(
              v,
              pitchDeg: pitchDeg,
              rollDeg: rollDeg,
            ),
          ),
        );

        final deskewed = ImuDeskew.deskewLandmarks(
          tilted,
          pitchDeg: pitchDeg,
          rollDeg: rollDeg,
        );

        final recoveredFlex = 180.0 -
            ImuDeskew.angleDegrees(
              deskewed[LandmarkIndex.leftHip]!,
              deskewed[LandmarkIndex.leftKnee]!,
              deskewed[LandmarkIndex.leftAnkle]!,
            );
        final recoveredLean = ImuDeskew.angleFromVerticalDeg(
          Landmark3D.midpoint(
            deskewed[LandmarkIndex.leftHip]!,
            deskewed[LandmarkIndex.rightHip]!,
          ),
          Landmark3D.midpoint(
            deskewed[LandmarkIndex.leftShoulder]!,
            deskewed[LandmarkIndex.rightShoulder]!,
          ),
        );

        expect(
          (recoveredFlex - groundTruthFlexDeg).abs(),
          lessThan(0.5),
          reason: 'Flexion error exceeded 0.5° at pitch=$pitchDeg°',
        );
        expect(
          (recoveredLean - groundTruthLeanDeg).abs(),
          lessThan(0.5),
          reason: 'Gravity-vertical torso lean error exceeded 0.5° at pitch=$pitchDeg°',
        );
      }

      // Demonstrate severe distortion on naive 2D camera projection at 18° floor pitch.
      final tilted18 = worldPose.map(
        (k, v) => MapEntry(
          k,
          ImuDeskew.tiltPointForSimulation(v, pitchDeg: 18.0, rollDeg: 0.0),
        ),
      );
      final naive2dFlex = 180.0 -
          ImuDeskew.naive2dAngleDegrees(
            tilted18[LandmarkIndex.leftHip]!,
            tilted18[LandmarkIndex.leftKnee]!,
            tilted18[LandmarkIndex.leftAnkle]!,
          );
      expect((naive2dFlex - groundTruthFlexDeg).abs(), greaterThan(10.0));
    });
  });

  group('OneEuroFilter Hold Jitter Suppression', () {
    test('significantly dampens high-frequency jitter during ISO_HOLD and resets cleanly', () {
      final filter = OneEuroFilter(minCutoff: 1.0, beta: 0.007, dCutoff: 1.0);
      final rawSamples = <double>[];
      final filteredSamples = <double>[];

      for (var i = 0; i < 90; i++) {
        final ts = i / 30.0;
        final noise = (i.isEven ? 3.0 : -3.0);
        final raw = 70.0 + noise;
        rawSamples.add(raw);
        filteredSamples.add(filter.filter(raw, ts));
      }

      double stdDev(List<double> values) {
        final mean = values.reduce((a, b) => a + b) / values.length;
        final variance = values
                .map((v) => (v - mean) * (v - mean))
                .reduce((a, b) => a + b) /
            values.length;
        return math.sqrt(variance);
      }

      // Compare steady-state hold samples after warm-up (frames 20..89).
      final rawStd = stdDev(rawSamples.sublist(20));
      final filtStd = stdDev(filteredSamples.sublist(20));
      expect(filtStd, lessThan(rawStd * 0.4));

      filter.reset();
      expect(filter.filter(42.5, 10.0), closeTo(42.5, 1e-6));
    });
  });

  group('5-State Clinical FSM Lifecycle across ALL 6 Locked Protocols', () {
    void verifyFullRepLifecycle({
      required String protocolId,
      required List<Map<int, Landmark3D>> sequence,
      int stepMs = 100,
    }) {
      final protocol = ExerciseProtocol.byId(protocolId);
      final engine = BiomechanicsEngine(protocol: protocol);
      final visitedPhases = <FsmPhase>[engine.currentSnapshot.phase];
      var sawGoodRepRise = false;

      var t = DateTime.utc(2026, 12, 19, 13, 0, 0);
      for (final worldPose in sequence) {
        t = t.add(Duration(milliseconds: stepMs));
        final snap = engine.processFrame(
          _makeFrame(ts: t, worldLandmarks: worldPose),
          imuPitchDeg: 17.4,
          imuRollDeg: 0.4,
        );
        if (visitedPhases.last != snap.phase) {
          visitedPhases.add(snap.phase);
        }
        if (snap.activeCueKey == 'GOOD_REP_RISE') {
          sawGoodRepRise = true;
        }
      }

      expect(
        visitedPhases,
        equals([
          FsmPhase.idle,
          FsmPhase.ready,
          FsmPhase.eccentric,
          FsmPhase.isoHold,
          FsmPhase.concentric,
          FsmPhase.ready,
        ]),
        reason: 'Unexpected FSM transition path for $protocolId: $visitedPhases',
      );
      expect(sawGoodRepRise, isTrue, reason: '$protocolId missed GOOD_REP_RISE cue');
      expect(engine.currentSnapshot.cleanReps, equals(1));
      expect(engine.currentSnapshot.compensatedReps, equals(0));

      final summary = engine.buildSessionSummary(
        patientId: 'pat_ramesh_01',
        language: SupportedLanguage.hi,
        imuPitchDeg: 17.4,
        imuRollDeg: 0.4,
        painVasBefore: 4,
        painVasAfter: 2,
        durationSec: 45,
      );
      final json = summary.toJson();
      expect(json['protocol_id'], equals(protocolId));
      expect(json['clean_reps'], equals(1));
      expect(json['compensated_reps'], equals(0));
      expect(json['aborted'], isFalse);
      expect(json['offline_recorded'], isTrue);
    }

    test('Protocol 1: mini_box_squat full clean rep lifecycle', () {
      // Controlled rehab tempo (~35°/s < 75°/s Fast Drop ceiling).
      final seq = <Map<int, Landmark3D>>[
        _squatWorld(flexDeg: 5),
        _squatWorld(flexDeg: 8),
        for (final a in _ramp(8.0, 68.0, 18)) _squatWorld(flexDeg: a),
        for (var i = 0; i < 18; i++) _squatWorld(flexDeg: 68.0), // 1.8s > 1.5s hold
        for (final a in _ramp(68.0, 6.0, 18)) _squatWorld(flexDeg: a),
      ];
      verifyFullRepLifecycle(protocolId: 'mini_box_squat', sequence: seq);
    });

    test('Protocol 2: terminal_knee_extension full clean rep lifecycle', () {
      // Controlled extension tempo (~25°/s < 70°/s ceiling).
      final seq = <Map<int, Landmark3D>>[
        _tkeWorld(extDeg: 138),
        _tkeWorld(extDeg: 140),
        for (final a in _ramp(140.0, 176.0, 15)) _tkeWorld(extDeg: a),
        for (var i = 0; i < 33; i++) _tkeWorld(extDeg: 176.0), // 3.3s > 3.0s hold
        for (final a in _ramp(176.0, 138.0, 15)) _tkeWorld(extDeg: a),
      ];
      verifyFullRepLifecycle(
        protocolId: 'terminal_knee_extension',
        sequence: seq,
      );
    });

    test('Protocol 3: shoulder_abduction full clean rep lifecycle', () {
      // Controlled arm abduction (~40°/s < 80°/s ceiling).
      final seq = <Map<int, Landmark3D>>[
        _shoulderAbdWorld(abdDeg: 14),
        _shoulderAbdWorld(abdDeg: 16),
        for (final a in _ramp(16.0, 96.0, 20)) _shoulderAbdWorld(abdDeg: a),
        for (var i = 0; i < 23; i++) _shoulderAbdWorld(abdDeg: 96.0), // 2.3s > 2.0s hold
        for (final a in _ramp(96.0, 14.0, 20)) _shoulderAbdWorld(abdDeg: a),
      ];
      verifyFullRepLifecycle(protocolId: 'shoulder_abduction', sequence: seq);
    });

    test('Protocol 4: glute_bridge full clean rep lifecycle', () {
      // Controlled bridge lift (~28°/s < 65°/s ceiling).
      final seq = <Map<int, Landmark3D>>[
        _gluteBridgeWorld(hipY: 0.28),
        _gluteBridgeWorld(hipY: 0.275),
        for (final y in _ramp(0.275, 0.138, 18)) _gluteBridgeWorld(hipY: y),
        for (var i = 0; i < 33; i++) _gluteBridgeWorld(hipY: 0.138), // ~173° for 3.3s
        for (final y in _ramp(0.138, 0.28, 18)) _gluteBridgeWorld(hipY: y),
      ];
      verifyFullRepLifecycle(protocolId: 'glute_bridge', sequence: seq);
    });

    test('Protocol 5: standing_hip_abduction full clean rep lifecycle', () {
      // Controlled lateral lift (~25°/s < 75°/s ceiling).
      final seq = <Map<int, Landmark3D>>[
        _standingHipAbdWorld(abdDeg: 3),
        _standingHipAbdWorld(abdDeg: 4),
        for (final a in _ramp(4.0, 34.0, 12)) _standingHipAbdWorld(abdDeg: a),
        for (var i = 0; i < 23; i++) _standingHipAbdWorld(abdDeg: 34.0), // 2.3s > 2.0s hold
        for (final a in _ramp(34.0, 4.0, 12)) _standingHipAbdWorld(abdDeg: a),
      ];
      verifyFullRepLifecycle(
        protocolId: 'standing_hip_abduction',
        sequence: seq,
      );
    });

    test('Protocol 6: single_leg_stance full clean 10s balance hold lifecycle', () {
      final seq = <Map<int, Landmark3D>>[
        _singleLegStanceWorld(liftMeters: 0.0),
        _singleLegStanceWorld(liftMeters: 0.0),
        _singleLegStanceWorld(liftMeters: 0.06), // ECCENTRIC lift
        for (var i = 0; i < 104; i++)
          _singleLegStanceWorld(liftMeters: 0.15, swayDeg: 2.0), // 10.4s > 10.0s hold
        _singleLegStanceWorld(liftMeters: 0.06), // CONCENTRIC lowering
        _singleLegStanceWorld(liftMeters: 0.0), // READY touchdown
      ];
      verifyFullRepLifecycle(protocolId: 'single_leg_stance', sequence: seq);
    });

    test('InteractiveKinematicPoseGenerator drives clean reps end-to-end across all 6 protocols', () {
      for (final proto in ExerciseProtocol.allProtocols) {
        final gen = InteractiveKinematicPoseGenerator();
        gen.configureProtocol(proto);
        final engine = BiomechanicsEngine(protocol: proto);

        // Simulate 14 seconds at 30 FPS (covers full 10s single_leg_stance hold too).
        var t = DateTime.utc(2026, 12, 19, 14, 0, 0);
        for (var i = 0; i < 420; i++) {
          t = t.add(const Duration(milliseconds: 33));
          final frame = gen.nextFrame(t, dtSec: 0.033);
          engine.processFrame(frame, imuPitchDeg: 17.4, imuRollDeg: 0.4);
        }

        expect(
          engine.currentSnapshot.cleanReps,
          greaterThanOrEqualTo(1),
          reason:
              'Interactive demo failed to complete a clean rep for ${proto.protocolId} '
              '(compensated=${engine.currentSnapshot.compensatedReps}, '
              'faults=${engine.currentSnapshot.faultCounts})',
        );
        expect(
          engine.currentSnapshot.compensatedReps,
          equals(0),
          reason:
              'Interactive demo clean cycle triggered false fault for ${proto.protocolId}: '
              '${engine.currentSnapshot.faultCounts}',
        );
      }
    });
  });

  group('Clinical Priority Queue Collision Resolution', () {
    test('Safe ROM Ceiling breach (Priority 1) suppresses Valgus (2), Trunk Lean (3), and Fast Drop (4)', () {
      final engine = BiomechanicsEngine(
        protocol: ExerciseProtocol.byId('mini_box_squat'),
      );
      var t = DateTime.utc(2026, 12, 19, 13, 10, 0);

      // Frame 1: neutral standing -> READY.
      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)),
        imuPitchDeg: 17.4,
        imuRollDeg: 0.4,
      );
      expect(engine.currentSnapshot.phase, equals(FsmPhase.ready));

      // Frame 2 (+50 ms): simultaneous Safe ROM (100° > 95°) + Valgus (>14°) + Trunk Lean (34° > 25°) + Fast Drop (>1000°/s).
      t = t.add(const Duration(milliseconds: 50));
      final snap = engine.processFrame(
        _makeFrame(
          ts: t,
          worldLandmarks: _squatWorld(
            flexDeg: 100.0,
            leftValgusMeters: 0.065,
            trunkLeanDeg: 34.0,
          ),
        ),
        imuPitchDeg: 17.4,
        imuRollDeg: 0.4,
      );

      expect(snap.activeFault, equals(ClinicalFaultType.painRomLimit));
      expect(snap.activeCueKey, equals('PAIN_ROM_LIMIT'));
      expect(snap.faultCounts['PAIN_ROM_LIMIT'], equals(1));
      expect(snap.faultCounts['PRIMARY_ALIGNMENT'], equals(0));
      expect(snap.faultCounts['POSTURAL_COMPENSATION'], equals(0));
      expect(snap.faultCounts['FAST_DROP'], equals(0));
    });

    test('Primary Alignment (Priority 2) suppresses Trunk Lean (3) and Fast Drop (4)', () {
      final engine = BiomechanicsEngine(
        protocol: ExerciseProtocol.byId('mini_box_squat'),
      );
      var t = DateTime.utc(2026, 12, 19, 13, 11, 0);

      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)),
        imuPitchDeg: 17.4,
      );

      t = t.add(const Duration(milliseconds: 50));
      final snap = engine.processFrame(
        _makeFrame(
          ts: t,
          worldLandmarks: _squatWorld(
            flexDeg: 68.0, // Safe depth (< 95°)
            leftValgusMeters: 0.065, // Severe left knee valgus (> 8°)
            trunkLeanDeg: 33.0, // Severe trunk lean (> 25°)
          ),
        ),
        imuPitchDeg: 17.4,
      );

      expect(snap.activeFault, equals(ClinicalFaultType.primaryAlignment));
      expect(snap.activeCueKey, equals('KNEE_VALGUS_LEFT'));
      expect(snap.highlightedFaultLandmarks, contains(LandmarkIndex.leftKnee));
      expect(snap.faultCounts['PRIMARY_ALIGNMENT'], equals(1));
      expect(snap.faultCounts['POSTURAL_COMPENSATION'], equals(0));
      expect(snap.faultCounts['FAST_DROP'], equals(0));
    });

    test('Fast Drop (Priority 4) fires on rapid uncontrolled descent and logs compensatedRep', () {
      final engine = BiomechanicsEngine(
        protocol: ExerciseProtocol.byId('mini_box_squat'),
      );
      var t = DateTime.utc(2026, 12, 19, 13, 11, 30);

      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)),
        imuPitchDeg: 17.4,
      );

      // Rapid uncontrolled drop (5° -> 68° in 250 ms = ~250°/s > 75°/s).
      var sawFastDrop = false;
      for (final a in _ramp(5.0, 68.0, 5)) {
        t = t.add(const Duration(milliseconds: 50));
        final snap = engine.processFrame(
          _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: a)),
          imuPitchDeg: 17.4,
        );
        if (snap.activeFault == ClinicalFaultType.fastDrop &&
            snap.activeCueKey == 'FAST_DROP') {
          sawFastDrop = true;
        }
      }
      expect(sawFastDrop, isTrue);

      // Hold & finish rep smoothly -> must count as compensatedRep (NOT cleanRep).
      for (var i = 0; i < 18; i++) {
        t = t.add(const Duration(milliseconds: 100));
        engine.processFrame(
          _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 68.0)),
          imuPitchDeg: 17.4,
        );
      }
      for (final a in _ramp(68.0, 5.0, 18)) {
        t = t.add(const Duration(milliseconds: 100));
        engine.processFrame(
          _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: a)),
          imuPitchDeg: 17.4,
        );
      }

      expect(engine.currentSnapshot.cleanReps, equals(0));
      expect(engine.currentSnapshot.compensatedReps, equals(1));
      expect(engine.currentSnapshot.faultCounts['FAST_DROP'], greaterThanOrEqualTo(1));
    });

    test('Clinician live Safe ROM Ceiling override immediately protects custom threshold', () {
      final protocol = ExerciseProtocol.byId('mini_box_squat');
      final engine = BiomechanicsEngine(protocol: protocol);
      engine.updatePrescription(
        ClinicianPrescription(
          patientId: 'pat_ramesh_01',
          protocolId: 'mini_box_squat',
          rehabPhaseLabel: 'Early Post-Op Guard',
          targetReps: 10,
          targetSets: 3,
          targetRomMinDeg: 40.0,
          targetRomMaxDeg: 70.0,
          safeRomCeilingDeg: 75.0,
          holdDurationSec: 1.5,
          clinicianNote: 'Strict 75 deg graft cap',
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );

      var t = DateTime.utc(2026, 12, 19, 13, 12, 0);
      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)),
        imuPitchDeg: 17.4,
      );
      t = t.add(const Duration(milliseconds: 500));
      final snap = engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 80.0)),
        imuPitchDeg: 17.4,
      );

      expect(snap.activeFault, equals(ClinicalFaultType.painRomLimit));
      expect(snap.activeCueKey, equals('PAIN_ROM_LIMIT'));
    });
  });

  group('Loose-Clothing Occlusion Safety Guard (visibility < 0.65)', () {
    test('pauses all fault scoring when knee visibility = 0.42 and emits OCCLUSION_PROMPT', () {
      final engine = BiomechanicsEngine(
        protocol: ExerciseProtocol.byId('mini_box_squat'),
      );
      var t = DateTime.utc(2026, 12, 19, 13, 15, 0);

      // Frame 1: READY.
      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 6)),
        imuPitchDeg: 17.4,
      );
      // Frame 2: Clean ECCENTRIC start.
      t = t.add(const Duration(milliseconds: 300));
      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 28)),
        imuPitchDeg: 17.4,
      );

      // Frame 3..7: Kurta occludes left knee (visibility = 0.42 < 0.65) while
      // presenting severe synthetic valgus & trunk lean -> MUST NOT fire any faults!
      BiomechanicsSnapshot? occludedSnap;
      for (var i = 0; i < 5; i++) {
        t = t.add(const Duration(milliseconds: 100));
        occludedSnap = engine.processFrame(
          _makeFrame(
            ts: t,
            worldLandmarks: _squatWorld(
              flexDeg: 65.0,
              leftValgusMeters: 0.08,
              trunkLeanDeg: 35.0,
              leftKneeVis: 0.42,
            ),
          ),
          imuPitchDeg: 17.4,
        );
      }

      expect(occludedSnap!.isOccluded, isTrue);
      expect(occludedSnap.fullBodyFramed, isFalse);
      expect(occludedSnap.activeCueKey, equals('OCCLUSION_PROMPT'));
      expect(occludedSnap.activeFault, isNull);
      expect(occludedSnap.highlightedFaultLandmarks, isEmpty);
      expect(occludedSnap.occlusionPauseCount, equals(1));
      expect(occludedSnap.faultCounts['PAIN_ROM_LIMIT'], equals(0));
      expect(occludedSnap.faultCounts['PRIMARY_ALIGNMENT'], equals(0));
      expect(occludedSnap.faultCounts['POSTURAL_COMPENSATION'], equals(0));
      expect(occludedSnap.faultCounts['FAST_DROP'], equals(0));

      // Verify OCCLUSION_PROMPT exists in all 5 locked languages.
      for (final lang in SupportedLanguage.values) {
        expect(ClinicalCues.voiceCue('OCCLUSION_PROMPT', lang), isNotEmpty);
      }

      // Visibility recovers -> tracking resumes cleanly.
      t = t.add(const Duration(milliseconds: 200));
      final recovered = engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 55.0)),
        imuPitchDeg: 17.4,
      );
      expect(recovered.isOccluded, isFalse);
      expect(recovered.fullBodyFramed, isTrue);
    });
  });

  group('Emergency Voice / Button Abort (<150 ms Safety Halt)', () {
    test('triggerEmergencyAbort transitions immediately to FsmPhase.aborted with VOICE_ABORT_ACK', () {
      final engine = BiomechanicsEngine(
        protocol: ExerciseProtocol.byId('mini_box_squat'),
      );
      var t = DateTime.utc(2026, 12, 19, 13, 20, 0);

      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)),
        imuPitchDeg: 17.4,
      );
      t = t.add(const Duration(milliseconds: 250));
      engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 50)),
        imuPitchDeg: 17.4,
      );

      final aborted = engine.triggerEmergencyAbort(reason: 'voice_abort');
      expect(aborted.phase, equals(FsmPhase.aborted));
      expect(aborted.activeCueKey, equals('VOICE_ABORT_ACK'));
      expect(aborted.depthProgress, equals(0.0));

      // Further incoming frames remain safely halted.
      t = t.add(const Duration(milliseconds: 100));
      final after = engine.processFrame(
        _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)),
        imuPitchDeg: 17.4,
      );
      expect(after.phase, equals(FsmPhase.aborted));
      expect(after.cleanReps, equals(0));

      final summary = engine.buildSessionSummary(
        patientId: 'pat_ramesh_01',
        language: SupportedLanguage.en,
        imuPitchDeg: 17.4,
        imuRollDeg: 0.4,
        painVasBefore: 4,
        painVasAfter: 5,
        durationSec: 18,
      );
      expect(summary.aborted, isTrue);
      expect(summary.abortReason, equals('voice_abort'));
    });
  });

  group('PoseStreamService Interactive Demo Generator', () {
    test('streams 30 FPS PoseFrames and honors looseClothingOcclusion injection', () async {
      final service = PoseStreamService();
      addTearDown(service.dispose);

      expect(service.webVideoViewType, equals('physiomirror-webcam-view'));

      final captured = <PoseFrame>[];
      final sub = service.frames.listen(captured.add);
      addTearDown(sub.cancel);

      service.startInteractiveDemo(ExerciseProtocol.byId('mini_box_squat'));
      service.injectDemoScenario(DemoFaultInjection.looseClothingOcclusion);

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(captured.length, greaterThanOrEqualTo(2));

      final latest = captured.last;
      expect(latest.landmarks[LandmarkIndex.leftKnee]!.visibility, lessThan(0.65));
      expect(latest.isLiveCamera, isFalse);
    });
  });

  group('High-Precision Biomechanical Formula Upgrades', () {
    test('cross-product atan2 stays exact (< 0.01°) near 180° full extension', () {
      const a = Landmark3D(x: 0.0, y: 0.0, z: 0.0, visibility: 0.99);
      const b = Landmark3D(x: 0.0, y: 0.42, z: 0.0, visibility: 0.99);
      // 179.5° interior angle (0.5° off perfectly straight)
      final rad = 0.5 * math.pi / 180.0;
      final c = Landmark3D(
        x: 0.42 * math.sin(rad),
        y: 0.42 + 0.42 * math.cos(rad),
        z: 0.0,
        visibility: 0.99,
      );
      final measured = ImuDeskew.angleDegrees(a, b, c);
      expect((measured - 179.5).abs(), lessThan(0.01));
    });

    test('Standing Hip Abduction rejects inward leg crossing (adduction = 0°)', () {
      final proto = ExerciseProtocol.byId('standing_hip_abduction');
      // Build upright posture where right leg crosses INWARD (toward left hip)
      final crossedRight = {
        LandmarkIndex.leftShoulder: const Landmark3D(x: -0.18, y: -0.50, z: 0.0, visibility: 0.95),
        LandmarkIndex.rightShoulder: const Landmark3D(x: 0.18, y: -0.50, z: 0.0, visibility: 0.95),
        LandmarkIndex.leftHip: const Landmark3D(x: -0.12, y: 0.0, z: 0.0, visibility: 0.95),
        LandmarkIndex.rightHip: const Landmark3D(x: 0.12, y: 0.0, z: 0.0, visibility: 0.95),
        LandmarkIndex.leftKnee: const Landmark3D(x: -0.12, y: 0.42, z: 0.0, visibility: 0.95),
        LandmarkIndex.rightKnee: const Landmark3D(x: -0.02, y: 0.41, z: 0.0, visibility: 0.95),
        LandmarkIndex.leftAnkle: const Landmark3D(x: -0.12, y: 0.84, z: 0.0, visibility: 0.95),
        LandmarkIndex.rightAnkle: const Landmark3D(x: -0.16, y: 0.80, z: 0.0, visibility: 0.95),
      };
      final metrics = ProtocolEvaluator.evaluate(
        protocol: proto,
        worldLandmarks: crossedRight,
        rawCameraLandmarks: crossedRight,
        targetRomMinDeg: proto.targetRomMinDeg,
        targetRomMaxDeg: proto.targetRomMaxDeg,
        safeRomCeilingDeg: proto.defaultSafeRomCeilingDeg,
      );
      expect(metrics.primaryAngleDeg, closeTo(0.0, 0.5));
    });

    test('180 ms micro-wobble tolerance preserves elder ISO_HOLD progress', () {
      final engine = BiomechanicsEngine(
        protocol: ExerciseProtocol.byId('mini_box_squat'),
      );
      var t = DateTime(2026, 12, 19, 10, 0, 0);

      // Neutral -> READY
      engine.processFrame(_makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 5)), imuPitchDeg: 17.4);
      // Enter eccentric & target band
      for (final deg in [25.0, 42.0, 56.0, 64.0, 65.0]) {
        t = t.add(const Duration(milliseconds: 120));
        engine.processFrame(_makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: deg)), imuPitchDeg: 17.4);
      }
      // Hold cleanly for 600 ms
      for (int i = 0; i < 6; i++) {
        t = t.add(const Duration(milliseconds: 100));
        engine.processFrame(_makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 65.0)), imuPitchDeg: 17.4);
      }
      final beforeWobble = engine.currentSnapshot.holdElapsedSec;
      expect(beforeWobble, greaterThan(0.5));

      // Brief 99 ms micro-dip out of band (< 180 ms grace) must NOT reset hold timer
      late BiomechanicsSnapshot wobbleSnap;
      for (int i = 0; i < 3; i++) {
        t = t.add(const Duration(milliseconds: 33));
        wobbleSnap = engine.processFrame(
          _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 30.0)),
          imuPitchDeg: 17.4,
        );
      }
      expect(wobbleSnap.phase, equals(FsmPhase.isoHold));
      expect(wobbleSnap.holdElapsedSec, greaterThanOrEqualTo(beforeWobble));

      // Sustained exit (> 180 ms out of band) cleanly resets back to eccentric
      for (int i = 0; i < 8; i++) {
        t = t.add(const Duration(milliseconds: 33));
        wobbleSnap = engine.processFrame(
          _makeFrame(ts: t, worldLandmarks: _squatWorld(flexDeg: 30.0)),
          imuPitchDeg: 17.4,
        );
      }
      expect(wobbleSnap.phase, equals(FsmPhase.eccentric));
      expect(wobbleSnap.holdElapsedSec, equals(0.0));
    });
  });
}
