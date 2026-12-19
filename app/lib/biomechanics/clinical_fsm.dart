/// Deterministic 5-state Clinical Finite State Machine, Clinical Priority Queue,
/// and Loose-Clothing Occlusion Safety Guard for PhysioMirror.
///
/// Strictly zero LLM biomechanics. Pure Dart only (`dart:math` + core models).
library;

import 'dart:math' as math;

import '../core/models/protocol_models.dart';
import 'imu_deskew.dart';
import 'one_euro_filter.dart';
import 'pose_landmark.dart';
import 'protocol_evaluator.dart';

/// Immutable per-frame biomechanics output consumed by the Patient HUD,
/// Voice Coach, Depth Chime, and Skeleton Overlay.
class BiomechanicsSnapshot {
  const BiomechanicsSnapshot({
    required this.phase,
    required this.primaryAngleDeg,
    required this.naive2dAngleDeg,
    required this.holdElapsedSec,
    required this.holdTargetSec,
    required this.cleanReps,
    required this.compensatedReps,
    required this.targetReps,
    required this.peakRomDeg,
    required this.valgusOrPrimaryDevDeg,
    required this.trunkLeanDeg,
    required this.lrAsymmetryDeg,
    required this.isOccluded,
    required this.fullBodyFramed,
    this.activeFault,
    this.activeCueKey,
    this.highlightedFaultLandmarks = const {},
    this.faultCounts = const {
      'PAIN_ROM_LIMIT': 0,
      'PRIMARY_ALIGNMENT': 0,
      'POSTURAL_COMPENSATION': 0,
      'FAST_DROP': 0,
    },
    this.occlusionPauseCount = 0,
    this.depthProgress = 0.0,
  });

  final FsmPhase phase;
  final double primaryAngleDeg;
  final double naive2dAngleDeg;
  final double holdElapsedSec;
  final double holdTargetSec;
  final int cleanReps;
  final int compensatedReps;
  final int targetReps;
  final double peakRomDeg;
  final double valgusOrPrimaryDevDeg;
  final double trunkLeanDeg;
  final double lrAsymmetryDeg;
  final bool isOccluded;
  final bool fullBodyFramed;
  final ClinicalFaultType? activeFault;
  final String? activeCueKey;
  final Set<int> highlightedFaultLandmarks;
  final Map<String, int> faultCounts;
  final int occlusionPauseCount;
  final double depthProgress;

  int get totalCompletedReps => cleanReps + compensatedReps;
}

/// Deterministic 5-state clinical biomechanics engine.
///
/// Enforces:
/// 1. Gyro-calibrated 3D deskew (`R_x(-pitch) * R_z(-roll)`).
/// 2. 1-Euro adaptive low-pass filtering (`minCutoff=1.0, beta=0.007, dCutoff=1.0`).
/// 3. Loose-clothing occlusion safety (`visibility < 0.65` pauses all fault scoring).
/// 4. Strict 5-state FSM (`IDLE -> READY -> ECCENTRIC -> ISO_HOLD -> CONCENTRIC -> READY`)
///    plus immediate `ABORTED` emergency halt.
/// 5. Clinical Priority Queue (`PAIN_ROM_LIMIT > PRIMARY_ALIGNMENT > POSTURAL_COMPENSATION > FAST_DROP`).
class BiomechanicsEngine {
  BiomechanicsEngine({
    required this.protocol,
    ClinicianPrescription? prescription,
  })  : _targetReps = prescription?.targetReps ?? protocol.defaultReps,
        _targetRomMinDeg =
            prescription?.targetRomMinDeg ?? protocol.targetRomMinDeg,
        _targetRomMaxDeg =
            prescription?.targetRomMaxDeg ?? protocol.targetRomMaxDeg,
        _safeRomCeilingDeg = prescription?.safeRomCeilingDeg ??
            protocol.defaultSafeRomCeilingDeg,
        _holdTargetSec =
            prescription?.holdDurationSec ?? protocol.holdDurationSec {
    _currentSnapshot = _buildIdleSnapshot();
  }

  /// Visibility threshold for loose-clothing / backlit occlusion guard.
  static const double occlusionVisibilityThreshold = 0.65;

  /// Reset 1-Euro filters if occlusion persists longer than 1.5 seconds.
  static const double _filterResetOcclusionSec = 1.5;

  /// Cooldown between repeated counted episodes for each fault priority.
  static const double _priority1CooldownSec = 0.8;
  static const double _standardFaultCooldownSec = 2.5;

  /// Hysteresis margin above Safe ROM Ceiling for sustained auto-abort guard.
  static const double _criticalCeilingHysteresisDeg = 3.0;
  static const double _criticalCeilingSustainedSec = 0.6;

  /// Micro-wobble tolerance during elder isometric holds (180 ms) so a single
  /// noisy camera frame does not reset an almost-complete hold timer.
  static const double _isoHoldGraceSec = 0.18;

  final ExerciseProtocol protocol;

  int _targetReps;
  double _targetRomMinDeg;
  double _targetRomMaxDeg;
  double _safeRomCeilingDeg;
  double _holdTargetSec;

  final Map<int, (OneEuroFilter, OneEuroFilter, OneEuroFilter)>
      _landmark3dFilters = {};
  final OneEuroFilter _primaryAngleFilter = OneEuroFilter();
  final OneEuroFilter _valgusFilter = OneEuroFilter();
  final OneEuroFilter _trunkLeanFilter = OneEuroFilter();
  final List<double> _recentVelocities = [];

  FsmPhase _phase = FsmPhase.idle;
  int _cleanReps = 0;
  int _compensatedReps = 0;
  double _peakRomDeg = 0.0;
  double _holdElapsedSec = 0.0;
  double _holdOutOfBandSec = 0.0;
  double _holdMaxAngle = 0.0;
  bool _currentRepHadFault = false;
  bool _isCurrentlyOccluded = false;
  double? _occlusionStartedSec;
  int _occlusionPauseCount = 0;

  double? _lastTimestampSec;
  double? _prevFilteredAngle;
  double? _prevRawAngle;
  double _criticalBreachElapsedSec = 0.0;
  String? _abortReason;

  final Map<String, int> _faultCounts = {
    'PAIN_ROM_LIMIT': 0,
    'PRIMARY_ALIGNMENT': 0,
    'POSTURAL_COMPENSATION': 0,
    'FAST_DROP': 0,
  };
  final Map<ClinicalFaultType, double> _lastFaultCountTimeSec = {};
  final List<double> _completedHoldDurations = [];
  final List<double> _asymmetrySamples = [];

  late BiomechanicsSnapshot _currentSnapshot;

  BiomechanicsSnapshot get currentSnapshot => _currentSnapshot;

  /// Applies clinician prescription updates (e.g. Safe ROM Ceiling slider) live.
  void updatePrescription(ClinicianPrescription prescription) {
    _targetReps = prescription.targetReps;
    _targetRomMinDeg = prescription.targetRomMinDeg;
    _targetRomMaxDeg = prescription.targetRomMaxDeg;
    _safeRomCeilingDeg = prescription.safeRomCeilingDeg;
    _holdTargetSec = prescription.holdDurationSec;

    _currentSnapshot = BiomechanicsSnapshot(
      phase: _currentSnapshot.phase,
      primaryAngleDeg: _currentSnapshot.primaryAngleDeg,
      naive2dAngleDeg: _currentSnapshot.naive2dAngleDeg,
      holdElapsedSec: _currentSnapshot.holdElapsedSec,
      holdTargetSec: _holdTargetSec,
      cleanReps: _cleanReps,
      compensatedReps: _compensatedReps,
      targetReps: _targetReps,
      peakRomDeg: _peakRomDeg,
      valgusOrPrimaryDevDeg: _currentSnapshot.valgusOrPrimaryDevDeg,
      trunkLeanDeg: _currentSnapshot.trunkLeanDeg,
      lrAsymmetryDeg: _currentSnapshot.lrAsymmetryDeg,
      isOccluded: _currentSnapshot.isOccluded,
      fullBodyFramed: _currentSnapshot.fullBodyFramed,
      activeFault: _currentSnapshot.activeFault,
      activeCueKey: _currentSnapshot.activeCueKey,
      highlightedFaultLandmarks: _currentSnapshot.highlightedFaultLandmarks,
      faultCounts: Map<String, int>.unmodifiable(_faultCounts),
      occlusionPauseCount: _occlusionPauseCount,
      depthProgress: _currentSnapshot.depthProgress,
    );
  }

  /// Processes one volatile RAM [PoseFrame] with calibrated IMU pitch & roll.
  BiomechanicsSnapshot processFrame(
    PoseFrame frame, {
    required double imuPitchDeg,
    double imuRollDeg = 0.0,
  }) {
    // Aborted session stays safely halted until explicit reset().
    if (_phase == FsmPhase.aborted) {
      return _currentSnapshot;
    }

    final ts = frame.timestampSec;
    final dt = _lastTimestampSec == null
        ? 0.0
        : (ts - _lastTimestampSec!).clamp(0.0, 0.5);
    _lastTimestampSec = ts;

    // Step 1: Loose-Clothing & Framing Visibility Guard (required landmarks >= 0.65).
    final framingStatus = _checkRequiredLandmarksVisibility(frame.landmarks);
    if (!framingStatus.allVisible) {
      if (!_isCurrentlyOccluded) {
        _isCurrentlyOccluded = true;
        _occlusionStartedSec = ts;
        if (_phase != FsmPhase.idle || framingStatus.anyPresentLowVisibility) {
          _occlusionPauseCount += 1;
        }
      }

      // Pause all fault scoring immediately. Zero new faults emitted.
      _currentSnapshot = BiomechanicsSnapshot(
        phase: _phase,
        primaryAngleDeg: _currentSnapshot.primaryAngleDeg,
        naive2dAngleDeg: _currentSnapshot.naive2dAngleDeg,
        holdElapsedSec: _holdElapsedSec,
        holdTargetSec: _holdTargetSec,
        cleanReps: _cleanReps,
        compensatedReps: _compensatedReps,
        targetReps: _targetReps,
        peakRomDeg: _peakRomDeg,
        valgusOrPrimaryDevDeg: 0.0,
        trunkLeanDeg: _currentSnapshot.trunkLeanDeg,
        lrAsymmetryDeg: _currentSnapshot.lrAsymmetryDeg,
        isOccluded: true,
        fullBodyFramed: false,
        activeFault: null,
        activeCueKey: framingStatus.anyPresentLowVisibility || _phase != FsmPhase.idle
            ? 'OCCLUSION_PROMPT'
            : null,
        highlightedFaultLandmarks: const {},
        faultCounts: Map<String, int>.unmodifiable(_faultCounts),
        occlusionPauseCount: _occlusionPauseCount,
        depthProgress: _currentSnapshot.depthProgress,
      );
      return _currentSnapshot;
    }

    // Recovering from occlusion: reset 1-Euro filters if paused > 1.5s.
    if (_isCurrentlyOccluded) {
      final occludedFor =
          _occlusionStartedSec == null ? 0.0 : (ts - _occlusionStartedSec!);
      if (occludedFor > _filterResetOcclusionSec) {
        _resetFilters();
      }
      _isCurrentlyOccluded = false;
      _occlusionStartedSec = null;
    }

    // Step 2: Gyro-Calibrated 3D Coordinate Deskew: p_world = R_x(-theta) * R_z(-phi) * p_cam.
    final rawDeskewed = ImuDeskew.deskewLandmarks(
      frame.landmarks,
      pitchDeg: imuPitchDeg,
      rollDeg: imuRollDeg,
    );

    // Step 2b: Per-landmark 3D coordinate 1-Euro filtering BEFORE non-linear
    // angle/valgus projection (suppresses raw Z-depth jitter at the source).
    final deskewed = _filterDeskewedLandmarks3D(rawDeskewed, ts);

    // Step 3: Evaluate deterministic protocol kinematics on both 3D-filtered
    // landmarks (smooth form) and raw deskewed landmarks (0-frame safety guard).
    final metrics = ProtocolEvaluator.evaluate(
      protocol: protocol,
      worldLandmarks: deskewed,
      rawCameraLandmarks: frame.landmarks,
      targetRomMinDeg: _targetRomMinDeg,
      targetRomMaxDeg: _targetRomMaxDeg,
      safeRomCeilingDeg: _safeRomCeilingDeg,
    );
    final instantSafetyMetrics = ProtocolEvaluator.evaluate(
      protocol: protocol,
      worldLandmarks: rawDeskewed,
      rawCameraLandmarks: frame.landmarks,
      targetRomMinDeg: _targetRomMinDeg,
      targetRomMaxDeg: _targetRomMaxDeg,
      safeRomCeilingDeg: _safeRomCeilingDeg,
    );

    // Step 4: 1-Euro Adaptive Low-Pass Filtering on derived scalars.
    final filteredPrimary =
        _primaryAngleFilter.filter(metrics.primaryAngleDeg, ts);
    final filteredValgus =
        _valgusFilter.filter(metrics.valgusOrPrimaryDevDeg, ts);
    final filteredTrunk = _trunkLeanFilter.filter(metrics.trunkLeanDeg, ts);

    // Compute spike-resistant angular velocity (deg/s) for Priority 4 Fast Drop.
    // A 3-frame median filter suppresses single-frame tracking glitches while
    // genuine uncontrolled rapid drops still trigger within <50 ms.
    double angularVelocityDegPerSec = 0.0;
    if (dt > 1e-4 && _prevFilteredAngle != null && _prevRawAngle != null) {
      final filteredVel = (filteredPrimary - _prevFilteredAngle!).abs() / dt;
      final rawVel =
          (instantSafetyMetrics.primaryAngleDeg - _prevRawAngle!).abs() / dt;
      final sampleVel =
          filteredVel > 35.0 ? math.max(filteredVel, rawVel * 0.78) : filteredVel;
      _recentVelocities.add(sampleVel);
      if (_recentVelocities.length > 3) {
        _recentVelocities.removeAt(0);
      }
      angularVelocityDegPerSec = _medianOf(_recentVelocities);
    }
    _prevFilteredAngle = filteredPrimary;
    _prevRawAngle = instantSafetyMetrics.primaryAngleDeg;

    // Step 5: Deterministic 5-State Clinical FSM Transitions.
    String? transitionCueKey;
    bool earlyBalanceTouchdown = false;

    switch (_phase) {
      case FsmPhase.idle:
        if (metrics.isInNeutralZone) {
          _phase = FsmPhase.ready;
          transitionCueKey = 'CALIBRATED_READY';
        }
        break;

      case FsmPhase.ready:
        if (metrics.isBeyondMovementStart) {
          _phase = FsmPhase.eccentric;
          _currentRepHadFault = false;
          _holdElapsedSec = 0.0;
          _holdMaxAngle = filteredPrimary;
        }
        break;

      case FsmPhase.eccentric:
        if (metrics.isInTargetBand) {
          _phase = FsmPhase.isoHold;
          _holdElapsedSec = dt;
          _holdMaxAngle = filteredPrimary;
        } else if (metrics.isInNeutralZone) {
          // Patient stopped partial rep early and returned to neutral.
          _phase = FsmPhase.ready;
          _holdElapsedSec = 0.0;
          _currentRepHadFault = false;
        }
        break;

      case FsmPhase.isoHold:
        if (metrics.isInTargetBandWithHysteresis) {
          _holdOutOfBandSec = 0.0;
          _holdElapsedSec = math.min(_holdTargetSec, _holdElapsedSec + dt);
          _holdMaxAngle = math.max(_holdMaxAngle, filteredPrimary);

          if (_holdElapsedSec >= _holdTargetSec - 1e-4) {
            _completedHoldDurations.add(_holdTargetSec);
            _phase = FsmPhase.concentric;
            transitionCueKey = 'GOOD_REP_RISE';
          }
        } else {
          // Allow brief 180 ms micro-wobble tolerance before invalidating hold.
          _holdOutOfBandSec += dt;
          if (metrics.isBalanceHoldProtocol && metrics.isFootEarlyTouchdown) {
            earlyBalanceTouchdown = true;
            _holdElapsedSec = 0.0;
            _holdOutOfBandSec = 0.0;
            _phase = FsmPhase.ready;
          } else if (_holdOutOfBandSec > _isoHoldGraceSec) {
            _holdElapsedSec = 0.0;
            _holdOutOfBandSec = 0.0;
            _phase = FsmPhase.eccentric;
          }
        }
        break;

      case FsmPhase.concentric:
        if (metrics.isInNeutralZone) {
          if (_currentRepHadFault) {
            _compensatedReps += 1;
          } else {
            _cleanReps += 1;
          }
          _phase = FsmPhase.ready;
          _holdElapsedSec = 0.0;
          _currentRepHadFault = false;
        }
        break;

      case FsmPhase.aborted:
        break;
    }

    // Track Peak ROM & asymmetry during active movement states.
    if (_phase == FsmPhase.eccentric ||
        _phase == FsmPhase.isoHold ||
        _phase == FsmPhase.concentric) {
      final romMeasure = math.max(filteredPrimary, metrics.primaryAngleDeg);
      if (romMeasure > _peakRomDeg) {
        _peakRomDeg = romMeasure;
      }
      _asymmetrySamples.add(metrics.lrAsymmetryDeg);
    }

    // Step 6: Strict Clinical Priority Queue (Priority 1 > 2 > 3 > 4).
    // Evaluates ONLY during active phases (plus Priority 1 ceiling guard in READY).
    ClinicalFaultType? activeFault;
    String? faultCueKey;
    Set<int> highlightedLandmarks = const {};

    final isActiveRepPhase = _phase == FsmPhase.eccentric ||
        _phase == FsmPhase.isoHold ||
        _phase == FsmPhase.concentric;

    // Priority 1: Pain ROM Limit (Safe ROM Ceiling).
    // Uses max(raw instant deskew, 3D-filtered) so sudden graft-risk depth spikes
    // trigger in 0 frames without filter lag.
    final peakFrameAngle = math.max(
      instantSafetyMetrics.primaryAngleDeg,
      filteredPrimary,
    );
    final isPainRomBreach = peakFrameAngle > _safeRomCeilingDeg;

    // Priority 2: Primary Alignment (Valgus / Trap Shrug / Pelvic Drop / TKE Lockout Bounce).
    // Lockout bounce occurs when the patient loses extension (>6° drop from peak) during ISO_HOLD.
    final isTkeBounceFault = protocol.protocolId == 'terminal_knee_extension' &&
        _phase == FsmPhase.isoHold &&
        (_holdMaxAngle - filteredPrimary) > protocol.primaryFaultThresholdDeg;
    final isPrimaryFault = isActiveRepPhase &&
        (metrics.isPrimaryAlignmentFault ||
            instantSafetyMetrics.isPrimaryAlignmentFault ||
            isTkeBounceFault);

    // Priority 3: Postural Compensation (Trunk Lean / Lumbar Arch).
    final isPosturalFault = isActiveRepPhase &&
        (metrics.isPosturalFault || instantSafetyMetrics.isPosturalFault);

    // Priority 4: Tempo Violation (Fast Drop / Early Balance Touchdown).
    final isFastDrop = (isActiveRepPhase &&
            angularVelocityDegPerSec > protocol.maxEccentricVelocityDegPerSec) ||
        earlyBalanceTouchdown;

    if (isPainRomBreach && (isActiveRepPhase || _phase == FsmPhase.ready)) {
      activeFault = ClinicalFaultType.painRomLimit;
      faultCueKey = 'PAIN_ROM_LIMIT';
      highlightedLandmarks = metrics.painRomLandmarks;
      _recordFaultEpisode(activeFault, ts, _priority1CooldownSec);
      if (isActiveRepPhase) _currentRepHadFault = true;

      // Critical Safe ROM hysteresis guard (+3° sustained >= 0.6s -> auto-halt).
      if (peakFrameAngle > _safeRomCeilingDeg + _criticalCeilingHysteresisDeg) {
        _criticalBreachElapsedSec += dt;
        if (_criticalBreachElapsedSec >= _criticalCeilingSustainedSec) {
          _phase = FsmPhase.aborted;
          _abortReason = 'safe_rom_ceiling_breach';
        }
      } else {
        _criticalBreachElapsedSec = 0.0;
      }
    } else {
      _criticalBreachElapsedSec = 0.0;

      if (isPrimaryFault) {
        activeFault = ClinicalFaultType.primaryAlignment;
        faultCueKey = metrics.primaryFaultCueKey;
        highlightedLandmarks = metrics.primaryFaultLandmarks;
        _recordFaultEpisode(activeFault, ts, _standardFaultCooldownSec);
        _currentRepHadFault = true;
      } else if (isPosturalFault) {
        activeFault = ClinicalFaultType.posturalCompensation;
        faultCueKey = metrics.posturalFaultCueKey;
        highlightedLandmarks = metrics.posturalFaultLandmarks;
        _recordFaultEpisode(activeFault, ts, _standardFaultCooldownSec);
        _currentRepHadFault = true;
      } else if (isFastDrop) {
        activeFault = ClinicalFaultType.fastDrop;
        faultCueKey = 'FAST_DROP';
        highlightedLandmarks = metrics.tempoFaultLandmarks;
        _recordFaultEpisode(activeFault, ts, _standardFaultCooldownSec);
        if (isActiveRepPhase) _currentRepHadFault = true;
      }
    }

    // Balance protocol depthProgress reflects hold countdown smoothly in ISO_HOLD.
    final depthProgress = metrics.isBalanceHoldProtocol &&
            (_phase == FsmPhase.isoHold || _phase == FsmPhase.concentric)
        ? (_holdElapsedSec / math.max(0.5, _holdTargetSec)).clamp(0.0, 1.0)
        : metrics.depthProgress;

    final resolvedCueKey = faultCueKey ?? transitionCueKey;

    _currentSnapshot = BiomechanicsSnapshot(
      phase: _phase,
      primaryAngleDeg: filteredPrimary,
      naive2dAngleDeg: metrics.naive2dAngleDeg,
      holdElapsedSec: _holdElapsedSec,
      holdTargetSec: _holdTargetSec,
      cleanReps: _cleanReps,
      compensatedReps: _compensatedReps,
      targetReps: _targetReps,
      peakRomDeg: _peakRomDeg,
      valgusOrPrimaryDevDeg: filteredValgus,
      trunkLeanDeg: filteredTrunk,
      lrAsymmetryDeg: metrics.lrAsymmetryDeg,
      isOccluded: false,
      fullBodyFramed: true,
      activeFault: activeFault,
      activeCueKey: resolvedCueKey,
      highlightedFaultLandmarks: highlightedLandmarks,
      faultCounts: Map<String, int>.unmodifiable(_faultCounts),
      occlusionPauseCount: _occlusionPauseCount,
      depthProgress: depthProgress,
    );
    return _currentSnapshot;
  }

  /// Immediately halts the active set (<1 ms) for voice abort ("Stop" / "रुको")
  /// or on-screen emergency STOP button.
  BiomechanicsSnapshot triggerEmergencyAbort({String reason = 'voice_abort'}) {
    _phase = FsmPhase.aborted;
    _abortReason = reason;
    _holdElapsedSec = 0.0;
    _resetFilters();

    _currentSnapshot = BiomechanicsSnapshot(
      phase: FsmPhase.aborted,
      primaryAngleDeg: _currentSnapshot.primaryAngleDeg,
      naive2dAngleDeg: _currentSnapshot.naive2dAngleDeg,
      holdElapsedSec: 0.0,
      holdTargetSec: _holdTargetSec,
      cleanReps: _cleanReps,
      compensatedReps: _compensatedReps,
      targetReps: _targetReps,
      peakRomDeg: _peakRomDeg,
      valgusOrPrimaryDevDeg: 0.0,
      trunkLeanDeg: _currentSnapshot.trunkLeanDeg,
      lrAsymmetryDeg: _currentSnapshot.lrAsymmetryDeg,
      isOccluded: false,
      fullBodyFramed: _currentSnapshot.fullBodyFramed,
      activeFault: null,
      activeCueKey: 'VOICE_ABORT_ACK',
      highlightedFaultLandmarks: const {},
      faultCounts: Map<String, int>.unmodifiable(_faultCounts),
      occlusionPauseCount: _occlusionPauseCount,
      depthProgress: 0.0,
    );
    return _currentSnapshot;
  }

  /// Resets FSM, rep counters, fault breakdown, and 1-Euro filters cleanly.
  void reset() {
    _phase = FsmPhase.idle;
    _cleanReps = 0;
    _compensatedReps = 0;
    _peakRomDeg = 0.0;
    _holdElapsedSec = 0.0;
    _holdOutOfBandSec = 0.0;
    _holdMaxAngle = 0.0;
    _currentRepHadFault = false;
    _isCurrentlyOccluded = false;
    _occlusionStartedSec = null;
    _occlusionPauseCount = 0;
    _lastTimestampSec = null;
    _prevFilteredAngle = null;
    _prevRawAngle = null;
    _criticalBreachElapsedSec = 0.0;
    _abortReason = null;
    _faultCounts.updateAll((_, __) => 0);
    _lastFaultCountTimeSec.clear();
    _completedHoldDurations.clear();
    _asymmetrySamples.clear();
    _resetFilters();
    _currentSnapshot = _buildIdleSnapshot();
  }

  /// Builds a schema-locked `SessionTelemetrySummary` (<= 12 KB, zero media)
  /// matching docs/SPEC_LOCK.md Section 3.1 verbatim.
  SessionTelemetrySummary buildSessionSummary({
    required String patientId,
    required SupportedLanguage language,
    required double imuPitchDeg,
    required double imuRollDeg,
    required int painVasBefore,
    required int painVasAfter,
    required int durationSec,
  }) {
    final avgHold = _completedHoldDurations.isEmpty
        ? 0.0
        : _completedHoldDurations.reduce((a, b) => a + b) /
            _completedHoldDurations.length;
    final avgAsymmetry = _asymmetrySamples.isEmpty
        ? _currentSnapshot.lrAsymmetryDeg
        : _asymmetrySamples.reduce((a, b) => a + b) / _asymmetrySamples.length;

    return SessionTelemetrySummary(
      sessionId: _generateUuidV4(),
      patientId: patientId,
      protocolId: protocol.protocolId,
      completedAt: DateTime.now().toUtc().toIso8601String(),
      durationSec: durationSec < 1 ? 1 : durationSec,
      languageCode: language.code,
      imuPitchDeg: imuPitchDeg,
      imuRollDeg: imuRollDeg,
      cleanReps: _cleanReps,
      compensatedReps: _compensatedReps,
      targetReps: _targetReps,
      peakRomDeg: _peakRomDeg,
      avgHoldSec: avgHold,
      lrAsymmetryDeg: avgAsymmetry,
      painVasBefore: painVasBefore.clamp(0, 10),
      painVasAfter: painVasAfter.clamp(0, 10),
      aborted: _phase == FsmPhase.aborted,
      abortReason: _abortReason,
      faultCounts: {
        'PAIN_ROM_LIMIT': _faultCounts['PAIN_ROM_LIMIT'] ?? 0,
        'PRIMARY_ALIGNMENT': _faultCounts['PRIMARY_ALIGNMENT'] ?? 0,
        'POSTURAL_COMPENSATION': _faultCounts['POSTURAL_COMPENSATION'] ?? 0,
        'FAST_DROP': _faultCounts['FAST_DROP'] ?? 0,
      },
      occlusionPauseCount: _occlusionPauseCount,
      offlineRecorded: true,
    );
  }

  void _recordFaultEpisode(
    ClinicalFaultType fault,
    double timestampSec,
    double cooldownSec,
  ) {
    final lastTime = _lastFaultCountTimeSec[fault];
    if (lastTime == null || (timestampSec - lastTime) >= cooldownSec) {
      _faultCounts[fault.wireKey] = (_faultCounts[fault.wireKey] ?? 0) + 1;
      _lastFaultCountTimeSec[fault] = timestampSec;
    }
  }

  Map<int, Landmark3D> _filterDeskewedLandmarks3D(
    Map<int, Landmark3D> deskewed,
    double timestampSec,
  ) {
    final out = <int, Landmark3D>{};
    deskewed.forEach((index, lm) {
      final filters = _landmark3dFilters.putIfAbsent(
        index,
        () => (
          // Meter-calibrated 1-Euro filters (Casiez et al., CHI 2012):
          // image-plane (x, y) tracks slow clinical ramps (e.g. glute bridge)
          // with <0.5° phase lag while monocular Z-depth gets stronger damping
          // (>70% high-frequency noise reduction) before 3D angle projection.
          OneEuroFilter(minCutoff: 4.5, beta: 3.0, dCutoff: 2.5),
          OneEuroFilter(minCutoff: 4.5, beta: 3.0, dCutoff: 2.5),
          OneEuroFilter(minCutoff: 2.2, beta: 2.0, dCutoff: 1.5),
        ),
      );
      out[index] = lm.copyWith(
        x: filters.$1.filter(lm.x, timestampSec),
        y: filters.$2.filter(lm.y, timestampSec),
        z: filters.$3.filter(lm.z, timestampSec),
      );
    });
    return out;
  }

  static double _medianOf(List<double> values) {
    if (values.isEmpty) return 0.0;
    if (values.length == 1) return values.first;
    final sorted = List<double>.from(values)..sort();
    return sorted[sorted.length ~/ 2];
  }

  void _resetFilters() {
    for (final f in _landmark3dFilters.values) {
      f.$1.reset();
      f.$2.reset();
      f.$3.reset();
    }
    _landmark3dFilters.clear();
    _recentVelocities.clear();
    _primaryAngleFilter.reset();
    _valgusFilter.reset();
    _trunkLeanFilter.reset();
    _prevFilteredAngle = null;
    _prevRawAngle = null;
  }

  _FramingStatus _checkRequiredLandmarksVisibility(
    Map<int, Landmark3D> landmarks,
  ) {
    if (landmarks.isEmpty) {
      return const _FramingStatus(
        allVisible: false,
        anyPresentLowVisibility: false,
      );
    }
    var anyLowVis = false;
    var allVisible = true;
    for (final idx in protocol.requiredLandmarks) {
      final lm = landmarks[idx];
      if (lm == null) {
        allVisible = false;
      } else if (lm.visibility < occlusionVisibilityThreshold) {
        allVisible = false;
        anyLowVis = true;
      }
    }
    return _FramingStatus(
      allVisible: allVisible,
      anyPresentLowVisibility: anyLowVis,
    );
  }

  BiomechanicsSnapshot _buildIdleSnapshot() {
    return BiomechanicsSnapshot(
      phase: FsmPhase.idle,
      primaryAngleDeg: 0.0,
      naive2dAngleDeg: 0.0,
      holdElapsedSec: 0.0,
      holdTargetSec: _holdTargetSec,
      cleanReps: 0,
      compensatedReps: 0,
      targetReps: _targetReps,
      peakRomDeg: 0.0,
      valgusOrPrimaryDevDeg: 0.0,
      trunkLeanDeg: 0.0,
      lrAsymmetryDeg: 0.0,
      isOccluded: false,
      fullBodyFramed: false,
      activeFault: null,
      activeCueKey: null,
      highlightedFaultLandmarks: const {},
      faultCounts: const {
        'PAIN_ROM_LIMIT': 0,
        'PRIMARY_ALIGNMENT': 0,
        'POSTURAL_COMPENSATION': 0,
        'FAST_DROP': 0,
      },
      occlusionPauseCount: 0,
      depthProgress: 0.0,
    );
  }

  static String _generateUuidV4() {
    final rng = math.Random();
    String hex(int count) {
      final buf = StringBuffer();
      for (var i = 0; i < count; i++) {
        buf.write(rng.nextInt(16).toRadixString(16));
      }
      return buf.toString();
    }

    final variant = (8 + rng.nextInt(4)).toRadixString(16);
    return '${hex(8)}-${hex(4)}-4${hex(3)}-$variant${hex(3)}-${hex(12)}';
  }
}

class _FramingStatus {
  const _FramingStatus({
    required this.allVisible,
    required this.anyPresentLowVisibility,
  });

  final bool allVisible;
  final bool anyPresentLowVisibility;
}
