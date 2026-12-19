import 'package:flutter/material.dart';

import '../../biomechanics/biomechanics.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/i18n/clinical_cues.dart';
import '../../core/models/protocol_models.dart';
import '../../core/theme/physio_theme.dart';
import '../../core/widgets/animated_mira_coach.dart';
import 'skeleton_painter.dart';

/// Intuitive split-view Guided Rehab Studio that teaches the exercise clearly:
/// - Left pane: Large 60 FPS articulated cartoon Coach Mira demonstrating exact
///   human posture, props, and rhythm PLUS live phase-synced Step 1 -> 2 -> 3
///   instructions in the patient's chosen language.
/// - Right pane: Live 33-joint IMU-deskewed 3D Skeleton mirror paired with a
///   labeled vertical Target ROM & Safe Ceiling gauge so patients and judges
///   see exactly how the deterministic engine evaluates every degree of motion.
class GuidedDemoStage extends StatelessWidget {
  const GuidedDemoStage({
    super.key,
    required this.protocol,
    required this.prescription,
    required this.frame,
    required this.snapshot,
    required this.language,
    required this.isAborted,
  });

  final ExerciseProtocol protocol;
  final ClinicianPrescription prescription;
  final PoseFrame? frame;
  final BiomechanicsSnapshot snapshot;
  final SupportedLanguage language;
  final bool isAborted;

  int get _activeStepIndex => switch (snapshot.phase) {
        FsmPhase.idle || FsmPhase.ready => 0,
        FsmPhase.eccentric => 1,
        FsmPhase.isoHold || FsmPhase.concentric => 2,
        FsmPhase.aborted => 0,
      };

  String _phaseChipText(AppStrings s) {
    final holdText = prescription.holdDurationSec ==
            prescription.holdDurationSec.truncateToDouble()
        ? '${prescription.holdDurationSec.toStringAsFixed(0)}s'
        : '${prescription.holdDurationSec.toStringAsFixed(1)}s';

    return switch (snapshot.phase) {
      FsmPhase.idle || FsmPhase.ready => s.phaseReady,
      FsmPhase.eccentric => s.phaseMove,
      FsmPhase.isoHold => '${s.phaseHold} · $holdText',
      FsmPhase.concentric => s.phaseReturn,
      FsmPhase.aborted => s.phaseStopped,
    };
  }

  String _liveExplanation(AppStrings s) {
    if (snapshot.isOccluded) {
      return s.looseClothingBanner;
    }
    if (snapshot.activeCueKey != null) {
      final cue = ClinicalCues.voiceCue(snapshot.activeCueKey!, language);
      if (cue.isNotEmpty) return cue;
    }
    final holdText = prescription.holdDurationSec ==
            prescription.holdDurationSec.truncateToDouble()
        ? '${prescription.holdDurationSec.toStringAsFixed(0)}s'
        : '${prescription.holdDurationSec.toStringAsFixed(1)}s';

    return switch (snapshot.phase) {
      FsmPhase.idle || FsmPhase.ready => s.protocolSteps(protocol).first,
      FsmPhase.eccentric => s.animationEccentricLabel(protocol.protocolId),
      FsmPhase.isoHold => s.animationHoldLabel(holdText),
      FsmPhase.concentric => s.animationReturnLabel(protocol.protocolId),
      FsmPhase.aborted => s.exerciseStoppedSafely,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(language);
    final hasFault = snapshot.activeFault != null;
    final isOccluded = snapshot.isOccluded;
    final explanation = _liveExplanation(s);
    final steps = s.protocolSteps(protocol);
    final activeIdx = _activeStepIndex.clamp(0, steps.length - 1);

    return Container(
      color: PhysioColors.paper,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Main Interactive Split Visual Area
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sideBySideWide = constraints.maxWidth >= 480;
                final showFullSteps =
                    sideBySideWide && constraints.maxHeight >= 250;

                // Pane A: Large Animated Cartoon Coach Mira + Live Phase-Synced Steps
                final coachPane = Container(
                  decoration: BoxDecoration(
                    color: PhysioColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PhysioColors.border),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: PhysioColors.spruce,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              s.miraLiveDemo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: PhysioColors.spruceDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: AnimatedMiraCoach(
                          protocol: protocol,
                          playing: !isAborted,
                          compact: !sideBySideWide,
                          showPhasePill: true,
                          holdSecondsOverride: prescription.holdDurationSec,
                          language: language,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (showFullSteps)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < steps.length; i++)
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: i == steps.length - 1 ? 0 : 4,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == activeIdx
                                        ? PhysioColors.sageWash
                                        : PhysioColors.paper,
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(
                                      color: i == activeIdx
                                          ? PhysioColors.spruce
                                          : PhysioColors.border,
                                      width: i == activeIdx ? 1.2 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 18,
                                        height: 18,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: i == activeIdx
                                              ? PhysioColors.spruce
                                              : PhysioColors.stone,
                                        ),
                                        child: Text(
                                          '${i + 1}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: i == activeIdx
                                                ? Colors.white
                                                : PhysioColors.slate,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          steps[i],
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: i == activeIdx
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: i == activeIdx
                                                ? PhysioColors.spruceDark
                                                : PhysioColors.slate,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: PhysioColors.sageWash,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: PhysioColors.sageBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 17,
                                height: 17,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: PhysioColors.spruce,
                                ),
                                child: Text(
                                  '${activeIdx + 1}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  steps[activeIdx],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: PhysioColors.spruceDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );

                // Pane B: Live 33-Joint 3D IMU-Deskewed Skeleton + Target ROM Gauge
                final mirrorPane = Container(
                  decoration: BoxDecoration(
                    color: PhysioColors.hudObsidian,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasFault
                          ? PhysioColors.terracotta
                          : PhysioColors.spruce.withValues(alpha: 0.45),
                      width: hasFault ? 1.8 : 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const CustomPaint(painter: _CalmMirrorGridPainter()),

                      // Real-time 3D deskewed skeleton overlay
                      Padding(
                        padding: const EdgeInsets.only(right: 46),
                        child: CustomPaint(
                          painter: SkeletonPainter(
                            frame: frame,
                            snapshot: snapshot,
                            mirrorX: false,
                            protocol: protocol,
                          ),
                        ),
                      ),

                      // Labeled vertical Target ROM & Safe Ceiling Gauge
                      Positioned(
                        top: 10,
                        right: 8,
                        bottom: 10,
                        width: 42,
                        child: _LiveRomZoneBar(
                          currentDeg: snapshot.primaryAngleDeg,
                          targetMinDeg: prescription.targetRomMinDeg,
                          targetMaxDeg: prescription.targetRomMaxDeg,
                          safeCeilingDeg: prescription.safeRomCeilingDeg,
                          hasFault: hasFault,
                        ),
                      ),

                      // Top-left live angle + FSM phase pill
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 54,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '3D IMU · ${snapshot.primaryAngleDeg.toStringAsFixed(0)}°',
                                style: PhysioTheme.telemetry(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: hasFault
                                      ? PhysioColors.hudAmber
                                      : PhysioColors.hudMint,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: PhysioColors.spruce.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: PhysioColors.hudMint
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                _phaseChipText(s),
                                style: PhysioTheme.telemetry(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: sideBySideWide ? 11 : 10, child: coachPane),
                    SizedBox(width: sideBySideWide ? 10 : 8),
                    Expanded(flex: sideBySideWide ? 10 : 10, child: mirrorPane),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // Live Plain-Language Step / Fault Explanation Banner
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: hasFault
                  ? PhysioColors.clayWash
                  : isOccluded
                      ? PhysioColors.stone
                      : PhysioColors.sageWash,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasFault
                    ? PhysioColors.terracotta
                    : isOccluded
                        ? PhysioColors.borderStrong
                        : PhysioColors.sageBorder,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasFault
                      ? Icons.warning_amber_rounded
                      : isOccluded
                          ? Icons.accessibility_new_rounded
                          : Icons.check_circle_outline_rounded,
                  size: 20,
                  color: hasFault
                      ? PhysioColors.terracotta
                      : PhysioColors.spruce,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        explanation,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: hasFault
                              ? PhysioColors.terracotta
                              : PhysioColors.ink,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.protocolFaultLabel(protocol)} · '
                        '${prescription.targetRomMinDeg.toStringAsFixed(0)}°–${prescription.targetRomMaxDeg.toStringAsFixed(0)}° · '
                        '${s.safeLimitLabel(prescription.safeRomCeilingDeg)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PhysioTheme.telemetry(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: PhysioColors.slate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical live ROM target zone meter showing 0° -> Target Band (green) ->
/// Safe ROM Ceiling (terracotta) with a real-time angle marker.
class _LiveRomZoneBar extends StatelessWidget {
  const _LiveRomZoneBar({
    required this.currentDeg,
    required this.targetMinDeg,
    required this.targetMaxDeg,
    required this.safeCeilingDeg,
    required this.hasFault,
  });

  final double currentDeg;
  final double targetMinDeg;
  final double targetMaxDeg;
  final double safeCeilingDeg;
  final bool hasFault;

  @override
  Widget build(BuildContext context) {
    final maxScale = (safeCeilingDeg * 1.15).clamp(30.0, 200.0);
    final currentRatio = (currentDeg / maxScale).clamp(0.0, 1.0);
    final minRatio = (targetMinDeg / maxScale).clamp(0.0, 1.0);
    final maxRatio = (targetMaxDeg / maxScale).clamp(0.0, 1.0);
    final ceilingRatio = (safeCeilingDeg / maxScale).clamp(0.0, 1.0);

    return Column(
      children: [
        Text(
          'MAX',
          style: PhysioTheme.telemetry(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: PhysioColors.hudAmber,
          ),
        ),
        Text(
          '${safeCeilingDeg.toStringAsFixed(0)}°',
          style: PhysioTheme.telemetry(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: PhysioColors.hudAmber,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              final ceilingTop = h * (1.0 - ceilingRatio);
              final targetTop = h * (1.0 - maxRatio);
              final targetHeight = (h * (maxRatio - minRatio)).clamp(8.0, h);
              final markerTop = (h * (1.0 - currentRatio) - 5).clamp(0.0, h - 10);

              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 10,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Positioned(
                    top: targetTop,
                    height: targetHeight,
                    child: Container(
                      width: 10,
                      decoration: BoxDecoration(
                        color: PhysioColors.hudMint.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Positioned(
                    top: ceilingTop,
                    left: 4,
                    right: 4,
                    child: Container(
                      height: 2.5,
                      color: PhysioColors.terracotta,
                    ),
                  ),
                  Positioned(
                    top: markerTop,
                    child: Container(
                      width: 18,
                      height: 10,
                      decoration: BoxDecoration(
                        color: hasFault
                            ? PhysioColors.terracotta
                            : PhysioColors.hudMint,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '0°',
          style: PhysioTheme.telemetry(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _CalmMirrorGridPainter extends CustomPainter {
  const _CalmMirrorGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1.0;

    const step = 36.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.drawLine(
      Offset(size.width * 0.46, 0),
      Offset(size.width * 0.46, size.height),
      Paint()
        ..color = PhysioColors.hudMint.withValues(alpha: 0.09)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
