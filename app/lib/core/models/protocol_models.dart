import 'package:flutter/foundation.dart';

/// Supported patient languages per SPEC_LOCK.md.
enum SupportedLanguage {
  en(code: 'en', bcp47: 'en-IN', shortLabel: 'EN', fullName: 'English'),
  hi(code: 'hi', bcp47: 'hi-IN', shortLabel: 'हिं', fullName: 'हिन्दी'),
  ta(code: 'ta', bcp47: 'ta-IN', shortLabel: 'தமி', fullName: 'தமிழ்'),
  te(code: 'te', bcp47: 'te-IN', shortLabel: 'తెలు', fullName: 'తెలుగు'),
  kn(code: 'kn', bcp47: 'kn-IN', shortLabel: 'ಕನ್ನ', fullName: 'ಕನ್ನಡ');

  const SupportedLanguage({
    required this.code,
    required this.bcp47,
    required this.shortLabel,
    required this.fullName,
  });

  final String code;
  final String bcp47;
  final String shortLabel;
  final String fullName;

  static SupportedLanguage fromCode(String code) {
    return SupportedLanguage.values.firstWhere(
      (l) => l.code == code.toLowerCase(),
      orElse: () => SupportedLanguage.en,
    );
  }
}

/// Strict 5-state clinical FSM + emergency ABORTED halt state.
enum FsmPhase {
  idle('IDLE', 'Waiting to frame'),
  ready('READY', 'Ready to move'),
  eccentric('ECCENTRIC', 'Controlled descent'),
  isoHold('ISO_HOLD', 'Hold steady'),
  concentric('CONCENTRIC', 'Smooth return'),
  aborted('ABORTED', 'Stopped safely');

  const FsmPhase(this.wireValue, this.label);
  final String wireValue;
  final String label;
}

/// Strict Clinical Priority Queue order (1 = highest priority).
enum ClinicalFaultType {
  painRomLimit(priority: 1, wireKey: 'PAIN_ROM_LIMIT', label: 'Safe ROM Limit'),
  primaryAlignment(
    priority: 2,
    wireKey: 'PRIMARY_ALIGNMENT',
    label: 'Joint Alignment',
  ),
  posturalCompensation(
    priority: 3,
    wireKey: 'POSTURAL_COMPENSATION',
    label: 'Posture Lean',
  ),
  fastDrop(priority: 4, wireKey: 'FAST_DROP', label: 'Fast Tempo');

  const ClinicalFaultType({
    required this.priority,
    required this.wireKey,
    required this.label,
  });

  final int priority;
  final String wireKey;
  final String label;
}

/// Immutable specification for each of the 6 locked clinical protocols.
@immutable
class ExerciseProtocol {
  const ExerciseProtocol({
    required this.protocolId,
    required this.displayName,
    required this.shortName,
    required this.indication,
    required this.primaryJointLabel,
    required this.requiredLandmarks,
    required this.targetRomMinDeg,
    required this.targetRomMaxDeg,
    required this.defaultSafeRomCeilingDeg,
    required this.holdDurationSec,
    required this.defaultReps,
    required this.defaultSets,
    required this.primaryFaultThresholdDeg,
    required this.posturalFaultThresholdDeg,
    required this.maxEccentricVelocityDegPerSec,
    required this.primaryFaultLabel,
    required this.cameraStanceHint,
    required this.patientSteps,
    required this.characterAssetPath,
  });

  final String protocolId;
  final String displayName;
  final String shortName;
  final String indication;
  final String primaryJointLabel;
  final List<int> requiredLandmarks;
  final double targetRomMinDeg;
  final double targetRomMaxDeg;
  final double defaultSafeRomCeilingDeg;
  final double holdDurationSec;
  final int defaultReps;
  final int defaultSets;
  final double primaryFaultThresholdDeg;
  final double posturalFaultThresholdDeg;
  final double maxEccentricVelocityDegPerSec;
  final String primaryFaultLabel;
  final String cameraStanceHint;
  final List<String> patientSteps;
  final String characterAssetPath;

  static const List<ExerciseProtocol> allProtocols = [
    ExerciseProtocol(
      protocolId: 'mini_box_squat',
      displayName: 'Mini / Box Squat (45–90°)',
      shortName: 'Mini Squat',
      indication: 'Post-ACL & Knee OA · Valgus & Depth Guard',
      primaryJointLabel: 'KNEE',
      requiredLandmarks: [11, 12, 23, 24, 25, 26, 27, 28, 31, 32],
      targetRomMinDeg: 45.0,
      targetRomMaxDeg: 85.0,
      defaultSafeRomCeilingDeg: 95.0,
      holdDurationSec: 1.5,
      defaultReps: 12,
      defaultSets: 3,
      primaryFaultThresholdDeg: 8.0,
      posturalFaultThresholdDeg: 25.0,
      maxEccentricVelocityDegPerSec: 75.0,
      primaryFaultLabel: 'Knee Valgus Guard',
      cameraStanceHint: 'Face the phone (or 30° diagonal if wearing loose attire), 5–6 ft back',
      patientSteps: [
        'Stand shoulder-width apart facing the propped phone, 5–6 feet back.',
        'Bend your knees slowly as if sitting toward a chair until you hear the chime.',
        'Hold steadily with knees aligned over your toes, then rise smoothly.',
      ],
      characterAssetPath: 'assets/characters/mini_box_squat.png',
    ),
    ExerciseProtocol(
      protocolId: 'terminal_knee_extension',
      displayName: 'Terminal Knee Extension',
      shortName: 'Knee Extension',
      indication: 'Total Knee Replacement · Lockout & Hold',
      primaryJointLabel: 'KNEE EXT',
      requiredLandmarks: [23, 24, 25, 26, 27, 28],
      targetRomMinDeg: 170.0,
      targetRomMaxDeg: 180.0,
      defaultSafeRomCeilingDeg: 183.0,
      holdDurationSec: 3.0,
      defaultReps: 15,
      defaultSets: 3,
      primaryFaultThresholdDeg: 6.0,
      posturalFaultThresholdDeg: 12.0,
      maxEccentricVelocityDegPerSec: 70.0,
      primaryFaultLabel: 'Lockout Stability Guard',
      cameraStanceHint: 'Sit sideways to the phone so your hip, knee, and ankle are clearly framed',
      patientSteps: [
        'Sit comfortably sideways on a sturdy chair so your full leg is visible.',
        'Tighten your thigh gently to straighten your knee smoothly.',
        'Hold straight for 3 slow seconds until the chime, then lower gently.',
      ],
      characterAssetPath: 'assets/characters/terminal_knee_extension.png',
    ),
    ExerciseProtocol(
      protocolId: 'shoulder_abduction',
      displayName: 'Shoulder Abduction',
      shortName: 'Shoulder Lift',
      indication: 'Frozen Shoulder · Trap Shrug & Lean Guard',
      primaryJointLabel: 'SHOULDER',
      requiredLandmarks: [11, 12, 13, 14, 15, 16, 23, 24],
      targetRomMinDeg: 75.0,
      targetRomMaxDeg: 120.0,
      defaultSafeRomCeilingDeg: 130.0,
      holdDurationSec: 2.0,
      defaultReps: 10,
      defaultSets: 3,
      primaryFaultThresholdDeg: 10.0,
      posturalFaultThresholdDeg: 12.0,
      maxEccentricVelocityDegPerSec: 80.0,
      primaryFaultLabel: 'Trap Shrug Guard',
      cameraStanceHint: 'Stand tall facing the phone with full arm reach visible',
      patientSteps: [
        'Stand tall facing the phone with both arms relaxed at your sides.',
        'Raise your affected arm slowly out to the side with thumb pointing up.',
        'Keep your shoulder relaxed down away from your ear, hold, then lower slowly.',
      ],
      characterAssetPath: 'assets/characters/shoulder_abduction.png',
    ),
    ExerciseProtocol(
      protocolId: 'glute_bridge',
      displayName: 'Glute Bridge',
      shortName: 'Glute Bridge',
      indication: 'Lower-Back Rehab · Lumbar Arch Guard',
      primaryJointLabel: 'HIP EXT',
      requiredLandmarks: [11, 12, 23, 24, 25, 26, 27, 28],
      targetRomMinDeg: 165.0,
      targetRomMaxDeg: 178.0,
      defaultSafeRomCeilingDeg: 185.0,
      holdDurationSec: 3.0,
      defaultReps: 12,
      defaultSets: 3,
      primaryFaultThresholdDeg: 8.0,
      posturalFaultThresholdDeg: 10.0,
      maxEccentricVelocityDegPerSec: 65.0,
      primaryFaultLabel: 'Lumbar Arch Guard',
      cameraStanceHint: 'Lie on a floor mat sideways to the propped phone',
      patientSteps: [
        'Lie on a mat sideways to the phone with knees bent and feet flat.',
        'Press through your heels to lift hips into a straight shoulder-to-knee line.',
        'Avoid over-arching your lower back; hold 3 seconds and lower gently.',
      ],
      characterAssetPath: 'assets/characters/glute_bridge.png',
    ),
    ExerciseProtocol(
      protocolId: 'standing_hip_abduction',
      displayName: 'Standing Hip Abduction',
      shortName: 'Hip Abduction',
      indication: 'Hip Recovery · Lateral Torso Lean Guard',
      primaryJointLabel: 'HIP ABD',
      requiredLandmarks: [11, 12, 23, 24, 25, 26, 27, 28],
      targetRomMinDeg: 25.0,
      targetRomMaxDeg: 40.0,
      defaultSafeRomCeilingDeg: 48.0,
      holdDurationSec: 2.0,
      defaultReps: 12,
      defaultSets: 2,
      primaryFaultThresholdDeg: 9.0,
      posturalFaultThresholdDeg: 12.0,
      maxEccentricVelocityDegPerSec: 75.0,
      primaryFaultLabel: 'Lateral Lean Guard',
      cameraStanceHint: 'Stand facing the phone with one hand lightly on a sturdy chair',
      patientSteps: [
        'Stand facing the phone with a sturdy chair beside you for balance.',
        'Lift your straight leg smoothly out to the side without tilting your torso.',
        'Hold briefly at the chime, then bring your leg back smoothly.',
      ],
      characterAssetPath: 'assets/characters/standing_hip_abduction.png',
    ),
    ExerciseProtocol(
      protocolId: 'single_leg_stance',
      displayName: 'Single-Leg Stance',
      shortName: 'Balance Hold',
      indication: 'Ankle Sprain & Elderly Fall Prevention',
      primaryJointLabel: 'SWAY',
      requiredLandmarks: [11, 12, 23, 24, 25, 26, 27, 28],
      targetRomMinDeg: 0.0,
      targetRomMaxDeg: 8.0,
      defaultSafeRomCeilingDeg: 18.0,
      holdDurationSec: 10.0,
      defaultReps: 5,
      defaultSets: 2,
      primaryFaultThresholdDeg: 10.0,
      posturalFaultThresholdDeg: 12.0,
      maxEccentricVelocityDegPerSec: 60.0,
      primaryFaultLabel: 'Fall Sway Guard',
      cameraStanceHint: 'Stand facing the phone right next to a chair or counter for safety',
      patientSteps: [
        'Stand facing the phone beside a stable chair or kitchen counter.',
        'Gently lift one foot a few inches off the floor and look straight ahead.',
        'Hold steadily until the chime; touch the chair anytime if unsteady.',
      ],
      characterAssetPath: 'assets/characters/single_leg_stance.png',
    ),
  ];

  static ExerciseProtocol byId(String id) {
    return allProtocols.firstWhere(
      (p) => p.protocolId == id,
      orElse: () => allProtocols.first,
    );
  }
}

/// Clinician-configured prescription & Safe ROM Ceiling override.
@immutable
class ClinicianPrescription {
  const ClinicianPrescription({
    required this.patientId,
    required this.protocolId,
    required this.rehabPhaseLabel,
    required this.targetReps,
    required this.targetSets,
    required this.targetRomMinDeg,
    required this.targetRomMaxDeg,
    required this.safeRomCeilingDeg,
    required this.holdDurationSec,
    required this.clinicianNote,
    required this.updatedAt,
  });

  final String patientId;
  final String protocolId;
  final String rehabPhaseLabel;
  final int targetReps;
  final int targetSets;
  final double targetRomMinDeg;
  final double targetRomMaxDeg;
  final double safeRomCeilingDeg;
  final double holdDurationSec;
  final String clinicianNote;
  final String updatedAt;

  ClinicianPrescription copyWith({
    String? rehabPhaseLabel,
    int? targetReps,
    int? targetSets,
    double? targetRomMinDeg,
    double? targetRomMaxDeg,
    double? safeRomCeilingDeg,
    double? holdDurationSec,
    String? clinicianNote,
    String? updatedAt,
  }) {
    return ClinicianPrescription(
      patientId: patientId,
      protocolId: protocolId,
      rehabPhaseLabel: rehabPhaseLabel ?? this.rehabPhaseLabel,
      targetReps: targetReps ?? this.targetReps,
      targetSets: targetSets ?? this.targetSets,
      targetRomMinDeg: targetRomMinDeg ?? this.targetRomMinDeg,
      targetRomMaxDeg: targetRomMaxDeg ?? this.targetRomMaxDeg,
      safeRomCeilingDeg: safeRomCeilingDeg ?? this.safeRomCeilingDeg,
      holdDurationSec: holdDurationSec ?? this.holdDurationSec,
      clinicianNote: clinicianNote ?? this.clinicianNote,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ClinicianPrescription.fromJson(Map<String, dynamic> json) {
    return ClinicianPrescription(
      patientId: json['patient_id'] as String? ?? 'pat_ramesh_01',
      protocolId: json['protocol_id'] as String,
      rehabPhaseLabel: json['rehab_phase_label'] as String? ?? 'Post-ACL Week 4',
      targetReps: (json['target_reps'] as num).toInt(),
      targetSets: (json['target_sets'] as num).toInt(),
      targetRomMinDeg: (json['target_rom_min_deg'] as num).toDouble(),
      targetRomMaxDeg: (json['target_rom_max_deg'] as num).toDouble(),
      safeRomCeilingDeg: (json['safe_rom_ceiling_deg'] as num).toDouble(),
      holdDurationSec: (json['hold_duration_sec'] as num).toDouble(),
      clinicianNote: json['clinician_note'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? DateTime.now().toUtc().toIso8601String(),
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'rehab_phase_label': rehabPhaseLabel,
        'target_reps': targetReps,
        'target_sets': targetSets,
        'target_rom_min_deg': targetRomMinDeg,
        'target_rom_max_deg': targetRomMaxDeg,
        'safe_rom_ceiling_deg': safeRomCeilingDeg,
        'hold_duration_sec': holdDurationSec,
        'clinician_note': clinicianNote,
      };
}

/// <= 12 KB structured session telemetry summary matching SPEC_LOCK.md Section 3.1.
@immutable
class SessionTelemetrySummary {
  const SessionTelemetrySummary({
    required this.sessionId,
    required this.patientId,
    required this.protocolId,
    required this.completedAt,
    required this.durationSec,
    required this.languageCode,
    required this.imuPitchDeg,
    required this.imuRollDeg,
    required this.cleanReps,
    required this.compensatedReps,
    required this.targetReps,
    required this.peakRomDeg,
    required this.avgHoldSec,
    required this.lrAsymmetryDeg,
    required this.painVasBefore,
    required this.painVasAfter,
    required this.aborted,
    this.abortReason,
    required this.faultCounts,
    required this.occlusionPauseCount,
    required this.offlineRecorded,
  });

  final String sessionId;
  final String patientId;
  final String protocolId;
  final String completedAt;
  final int durationSec;
  final String languageCode;
  final double imuPitchDeg;
  final double imuRollDeg;
  final int cleanReps;
  final int compensatedReps;
  final int targetReps;
  final double peakRomDeg;
  final double avgHoldSec;
  final double lrAsymmetryDeg;
  final int painVasBefore;
  final int painVasAfter;
  final bool aborted;
  final String? abortReason;
  final Map<String, int> faultCounts;
  final int occlusionPauseCount;
  final bool offlineRecorded;

  SessionTelemetrySummary copyWith({
    int? painVasBefore,
    int? painVasAfter,
    bool? offlineRecorded,
  }) {
    return SessionTelemetrySummary(
      sessionId: sessionId,
      patientId: patientId,
      protocolId: protocolId,
      completedAt: completedAt,
      durationSec: durationSec,
      languageCode: languageCode,
      imuPitchDeg: imuPitchDeg,
      imuRollDeg: imuRollDeg,
      cleanReps: cleanReps,
      compensatedReps: compensatedReps,
      targetReps: targetReps,
      peakRomDeg: peakRomDeg,
      avgHoldSec: avgHoldSec,
      lrAsymmetryDeg: lrAsymmetryDeg,
      painVasBefore: painVasBefore ?? this.painVasBefore,
      painVasAfter: painVasAfter ?? this.painVasAfter,
      aborted: aborted,
      abortReason: abortReason,
      faultCounts: faultCounts,
      occlusionPauseCount: occlusionPauseCount,
      offlineRecorded: offlineRecorded ?? this.offlineRecorded,
    );
  }

  Map<String, dynamic> toJson() => {
        'session_id': sessionId,
        'patient_id': patientId,
        'protocol_id': protocolId,
        'completed_at': completedAt,
        'duration_sec': durationSec,
        'language_code': languageCode,
        'imu_pitch_deg': double.parse(imuPitchDeg.toStringAsFixed(1)),
        'imu_roll_deg': double.parse(imuRollDeg.toStringAsFixed(1)),
        'clean_reps': cleanReps,
        'compensated_reps': compensatedReps,
        'target_reps': targetReps,
        'peak_rom_deg': double.parse(peakRomDeg.toStringAsFixed(1)),
        'avg_hold_sec': double.parse(avgHoldSec.toStringAsFixed(1)),
        'lr_asymmetry_deg': double.parse(lrAsymmetryDeg.toStringAsFixed(1)),
        'pain_vas_before': painVasBefore,
        'pain_vas_after': painVasAfter,
        'aborted': aborted,
        'abort_reason': abortReason,
        'fault_counts': {
          'PAIN_ROM_LIMIT': faultCounts['PAIN_ROM_LIMIT'] ?? 0,
          'PRIMARY_ALIGNMENT': faultCounts['PRIMARY_ALIGNMENT'] ?? 0,
          'POSTURAL_COMPENSATION': faultCounts['POSTURAL_COMPENSATION'] ?? 0,
          'FAST_DROP': faultCounts['FAST_DROP'] ?? 0,
        },
        'occlusion_pause_count': occlusionPauseCount,
        'offline_recorded': offlineRecorded,
      };

  factory SessionTelemetrySummary.fromJson(Map<String, dynamic> json) {
    final rawFaults = (json['fault_counts'] as Map<String, dynamic>?) ?? {};
    return SessionTelemetrySummary(
      sessionId: json['session_id'] as String,
      patientId: json['patient_id'] as String,
      protocolId: json['protocol_id'] as String,
      completedAt: json['completed_at'] as String,
      durationSec: (json['duration_sec'] as num).toInt(),
      languageCode: json['language_code'] as String? ?? 'en',
      imuPitchDeg: (json['imu_pitch_deg'] as num?)?.toDouble() ?? 17.4,
      imuRollDeg: (json['imu_roll_deg'] as num?)?.toDouble() ?? 0.4,
      cleanReps: (json['clean_reps'] as num).toInt(),
      compensatedReps: (json['compensated_reps'] as num).toInt(),
      targetReps: (json['target_reps'] as num).toInt(),
      peakRomDeg: (json['peak_rom_deg'] as num).toDouble(),
      avgHoldSec: (json['avg_hold_sec'] as num).toDouble(),
      lrAsymmetryDeg: (json['lr_asymmetry_deg'] as num).toDouble(),
      painVasBefore: (json['pain_vas_before'] as num).toInt(),
      painVasAfter: (json['pain_vas_after'] as num).toInt(),
      aborted: json['aborted'] as bool? ?? false,
      abortReason: json['abort_reason'] as String?,
      faultCounts: {
        'PAIN_ROM_LIMIT': (rawFaults['PAIN_ROM_LIMIT'] as num?)?.toInt() ?? 0,
        'PRIMARY_ALIGNMENT':
            (rawFaults['PRIMARY_ALIGNMENT'] as num?)?.toInt() ?? 0,
        'POSTURAL_COMPENSATION':
            (rawFaults['POSTURAL_COMPENSATION'] as num?)?.toInt() ?? 0,
        'FAST_DROP': (rawFaults['FAST_DROP'] as num?)?.toInt() ?? 0,
      },
      occlusionPauseCount: (json['occlusion_pause_count'] as num?)?.toInt() ?? 0,
      offlineRecorded: json['offline_recorded'] as bool? ?? true,
    );
  }
}

/// 7-day trend data point for the WhatsApp Doctor Card and Physician Dashboard.
@immutable
class DailyRomPoint {
  const DailyRomPoint({
    required this.dayLabel,
    required this.peakRomDeg,
    required this.cleanReps,
    required this.completed,
  });

  final String dayLabel;
  final double peakRomDeg;
  final int cleanReps;
  final bool completed;

  factory DailyRomPoint.fromJson(Map<String, dynamic> json) {
    return DailyRomPoint(
      dayLabel: json['day_label'] as String,
      peakRomDeg: (json['peak_rom_deg'] as num).toDouble(),
      cleanReps: (json['clean_reps'] as num?)?.toInt() ?? 0,
      completed: json['completed'] as bool? ?? true,
    );
  }
}

/// Complete clinician & patient progress snapshot matching Slide 6 + SPEC_LOCK.
@immutable
class PatientProgressData {
  const PatientProgressData({
    required this.patientId,
    required this.patientName,
    required this.patientAge,
    required this.clinicianName,
    required this.rehabPhaseLabel,
    required this.adherenceDays,
    required this.adherenceTotalDays,
    required this.totalCleanReps,
    required this.totalCompensatedReps,
    required this.peakFlexionDeg,
    required this.peakFlexionDeltaDeg,
    required this.valgusRatePercent,
    required this.previousValgusRatePercent,
    required this.lrAsymmetryDeg,
    required this.painVasStart,
    required this.painVasCurrent,
    required this.sevenDayTrend,
    required this.faultBreakdown,
    required this.prescriptions,
    required this.recentSessions,
  });

  final String patientId;
  final String patientName;
  final int patientAge;
  final String clinicianName;
  final String rehabPhaseLabel;
  final int adherenceDays;
  final int adherenceTotalDays;
  final int totalCleanReps;
  final int totalCompensatedReps;
  final double peakFlexionDeg;
  final double peakFlexionDeltaDeg;
  final int valgusRatePercent;
  final int previousValgusRatePercent;
  final double lrAsymmetryDeg;
  final int painVasStart;
  final int painVasCurrent;
  final List<DailyRomPoint> sevenDayTrend;
  final Map<String, int> faultBreakdown;
  final List<ClinicianPrescription> prescriptions;
  final List<SessionTelemetrySummary> recentSessions;

  ClinicianPrescription prescriptionFor(String protocolId) {
    return prescriptions.firstWhere(
      (p) => p.protocolId == protocolId,
      orElse: () {
        final proto = ExerciseProtocol.byId(protocolId);
        return ClinicianPrescription(
          patientId: patientId,
          protocolId: protocolId,
          rehabPhaseLabel: rehabPhaseLabel,
          targetReps: proto.defaultReps,
          targetSets: proto.defaultSets,
          targetRomMinDeg: proto.targetRomMinDeg,
          targetRomMaxDeg: proto.targetRomMaxDeg,
          safeRomCeilingDeg: proto.defaultSafeRomCeilingDeg,
          holdDurationSec: proto.holdDurationSec,
          clinicianNote: 'Follow smooth controlled tempo within safe ceiling.',
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        );
      },
    );
  }

  /// Offline-first seeded Week 4 Post-ACL snapshot matching Slide 6 verbatim.
  static PatientProgressData offlineDemoSeed() {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return PatientProgressData(
      patientId: 'pat_ramesh_01',
      patientName: 'Sunita Sharma',
      patientAge: 62,
      clinicianName: 'Dr. Meera Nair, MPT',
      rehabPhaseLabel: 'Post-ACL Week 4 · Mini-Squat (85°) & Knee Ext',
      adherenceDays: 6,
      adherenceTotalDays: 7,
      totalCleanReps: 164,
      totalCompensatedReps: 22,
      peakFlexionDeg: 88.4,
      peakFlexionDeltaDeg: 12.1,
      valgusRatePercent: 9,
      previousValgusRatePercent: 28,
      lrAsymmetryDeg: 3.2,
      painVasStart: 4,
      painVasCurrent: 2,
      sevenDayTrend: const [
        DailyRomPoint(dayLabel: 'D1', peakRomDeg: 75.0, cleanReps: 24, completed: true),
        DailyRomPoint(dayLabel: 'D2', peakRomDeg: 77.2, cleanReps: 26, completed: true),
        DailyRomPoint(dayLabel: 'D3', peakRomDeg: 79.8, cleanReps: 28, completed: true),
        DailyRomPoint(dayLabel: 'D4', peakRomDeg: 79.8, cleanReps: 0, completed: false),
        DailyRomPoint(dayLabel: 'D5', peakRomDeg: 84.5, cleanReps: 30, completed: true),
        DailyRomPoint(dayLabel: 'D6', peakRomDeg: 86.9, cleanReps: 26, completed: true),
        DailyRomPoint(dayLabel: 'D7', peakRomDeg: 88.4, cleanReps: 30, completed: true),
      ],
      faultBreakdown: const {
        'PAIN_ROM_LIMIT': 1,
        'PRIMARY_ALIGNMENT': 12,
        'POSTURAL_COMPENSATION': 5,
        'FAST_DROP': 4,
      },
      prescriptions: ExerciseProtocol.allProtocols
          .map(
            (p) => ClinicianPrescription(
              patientId: 'pat_ramesh_01',
              protocolId: p.protocolId,
              rehabPhaseLabel: 'Post-ACL Week 4',
              targetReps: p.defaultReps,
              targetSets: p.defaultSets,
              targetRomMinDeg: p.targetRomMinDeg,
              targetRomMaxDeg: p.targetRomMaxDeg,
              safeRomCeilingDeg: p.defaultSafeRomCeilingDeg,
              holdDurationSec: p.holdDurationSec,
              clinicianNote:
                  'Keep movement smooth and stop immediately if sharp joint pain arises.',
              updatedAt: nowIso,
            ),
          )
          .toList(),
      recentSessions: const [],
    );
  }

  factory PatientProgressData.fromJson(Map<String, dynamic> json) {
    final trendRaw = (json['seven_day_trend'] as List<dynamic>? ?? []);
    final rxRaw = (json['prescriptions'] as List<dynamic>? ?? []);
    final sessRaw = (json['recent_sessions'] as List<dynamic>? ?? []);
    final faultRaw = (json['fault_breakdown'] as Map<String, dynamic>? ?? {});
    return PatientProgressData(
      patientId: json['patient_id'] as String? ?? 'pat_ramesh_01',
      patientName: (json['display_name'] as String?) ??
          (json['patient_name'] as String?) ??
          'Sunita Sharma',
      patientAge: (json['patient_age'] as num?)?.toInt() ?? 62,
      clinicianName: json['clinician_name'] as String? ?? 'Dr. Meera Nair, MPT',
      rehabPhaseLabel: json['rehab_phase_label'] as String? ??
          'Post-ACL Week 4 · Mini-Squat (85°) & Knee Ext',
      adherenceDays: (json['adherence_days'] as num?)?.toInt() ?? 6,
      adherenceTotalDays: (json['adherence_total_days'] as num?)?.toInt() ?? 7,
      totalCleanReps: (json['total_clean_reps'] as num?)?.toInt() ?? 164,
      totalCompensatedReps:
          (json['total_compensated_reps'] as num?)?.toInt() ?? 22,
      peakFlexionDeg: (json['peak_flexion_deg'] as num?)?.toDouble() ?? 88.4,
      peakFlexionDeltaDeg:
          (json['peak_flexion_delta_deg'] as num?)?.toDouble() ?? 12.1,
      valgusRatePercent: (json['valgus_rate_percent'] as num?)?.toInt() ?? 9,
      previousValgusRatePercent:
          (json['previous_valgus_rate_percent'] as num?)?.toInt() ?? 28,
      lrAsymmetryDeg: (json['lr_asymmetry_deg'] as num?)?.toDouble() ?? 3.2,
      painVasStart: (json['pain_vas_start'] as num?)?.toInt() ?? 4,
      painVasCurrent: (json['pain_vas_current'] as num?)?.toInt() ?? 2,
      sevenDayTrend: trendRaw
          .map((e) => DailyRomPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      faultBreakdown: faultRaw.map((k, v) => MapEntry(k, (v as num).toInt())),
      prescriptions: rxRaw
          .map((e) => ClinicianPrescription.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentSessions: sessRaw
          .map(
            (e) => SessionTelemetrySummary.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

/// Multilingual structured summary response from Gemini or offline template.
@immutable
class ClinicalSummaryData {
  const ClinicalSummaryData({
    required this.patientId,
    required this.languageCode,
    required this.source,
    required this.patientEncouragement,
    required this.clinicianNote,
    required this.safetyDisclaimer,
  });

  final String patientId;
  final String languageCode;
  final String source;
  final String patientEncouragement;
  final String clinicianNote;
  final String safetyDisclaimer;

  factory ClinicalSummaryData.fromJson(Map<String, dynamic> json) {
    return ClinicalSummaryData(
      patientId: json['patient_id'] as String? ?? 'pat_ramesh_01',
      languageCode: json['language_code'] as String? ?? 'en',
      source: json['source'] as String? ?? 'deterministic-offline-fallback',
      patientEncouragement: json['patient_encouragement'] as String? ?? '',
      clinicianNote: json['clinician_note'] as String? ?? '',
      safetyDisclaimer: json['safety_disclaimer'] as String? ??
          'Adherence & form guidance aid for clinician-prescribed physiotherapy. Not a diagnostic or medical prescription device.',
    );
  }
}

/// Single chat turn for the PhysioMirror Care Assistant Chatbot ("Mira").
@immutable
class AssistantChatMessage {
  const AssistantChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.safetyEscalated = false,
    this.source,
    this.suggestedPrompts = const [],
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final bool safetyEscalated;
  final String? source;
  final List<String> suggestedPrompts;
}
