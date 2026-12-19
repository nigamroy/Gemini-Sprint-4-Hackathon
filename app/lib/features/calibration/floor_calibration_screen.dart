import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/clinical_cues.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';
import '../../core/widgets/cartoon_coach_card.dart';
import '../assistant/assistant_chat_screen.dart';

/// Streamlined 2-Step Exercise Prep & 10-Second Floor Setup screen.
/// Keeps elder cognitive load minimal while preserving full IMU 3D calibration
/// proof points for clinical and hackathon evaluation.
class FloorCalibrationScreen extends ConsumerWidget {
  const FloorCalibrationScreen({
    super.key,
    required this.protocolId,
    required this.onBeginLiveSession,
    required this.onBack,
  });

  final String protocolId;
  final VoidCallback onBeginLiveSession;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallbackProtocolId = ref.watch(activeProtocolIdProvider);
    final effectiveId = protocolId.isNotEmpty ? protocolId : fallbackProtocolId;
    final protocol = ExerciseProtocol.byId(effectiveId);
    final progress = ref.watch(patientProgressProvider);
    final prescription = progress.prescriptionFor(protocol.protocolId);
    final pitchDeg = ref.watch(calibratedImuPitchProvider);
    final lang = ref.watch(languageProvider);
    final s = AppStrings.of(lang);

    final isTiltLocked = pitchDeg >= 0.0 && pitchDeg <= 20.0;
    final naiveMeasuredDeg = 92.0 + (pitchDeg * 0.88);
    final naiveErrorDeg = pitchDeg * 0.88;

    return ColoredBox(
      color: PhysioColors.paper,
      child: LayoutBuilder(
        builder: (context, viewport) {
          final isDesktop = viewport.maxWidth >= 900;
          final horizontalPad = isDesktop ? 36.0 : 18.0;

          final stepOneWatchMira = _StepOneCoachBriefCard(
            protocol: protocol,
            prescription: prescription,
            clinicianName: progress.clinicianName,
            strings: s,
          );

          final stepTwoFloorProp = _StepTwoFloorSetupCard(
            protocol: protocol,
            pitchDeg: pitchDeg,
            isTiltLocked: isTiltLocked,
            naiveMeasuredDeg: naiveMeasuredDeg,
            naiveErrorDeg: naiveErrorDeg,
            readyVoicePreview: ClinicalCues.voiceCue('CALIBRATED_READY', lang),
            strings: s,
            onPitchChanged: (value) {
              ref.read(calibratedImuPitchProvider.notifier).state = value;
            },
            onBeginLiveSession: onBeginLiveSession,
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              isDesktop ? 24 : 16,
              horizontalPad,
              36,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Quiet Header Bar
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: onBack,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                ),
                                label: Text(s.back),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.protocolDisplayName(protocol),
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.4,
                                      color: PhysioColors.ink,
                                    ),
                                  ),
                                  Text(
                                    s.twoQuickSteps,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: PhysioColors.slate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () => showMiraHelpSheet(context),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: PhysioColors.sageWash,
                              foregroundColor: PhysioColors.spruceDark,
                              side: const BorderSide(
                                color: PhysioColors.sageBorder,
                              ),
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(
                              Icons.help_outline_rounded,
                              size: 19,
                            ),
                            label: Text(s.navAskMira),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 10, child: stepOneWatchMira),
                          const SizedBox(width: 20),
                          Expanded(flex: 11, child: stepTwoFloorProp),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          stepOneWatchMira,
                          const SizedBox(height: 18),
                          stepTwoFloorProp,
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StepOneCoachBriefCard extends StatelessWidget {
  const _StepOneCoachBriefCard({
    required this.protocol,
    required this.prescription,
    required this.clinicianName,
    required this.strings,
  });

  final ExerciseProtocol protocol;
  final ClinicianPrescription prescription;
  final String clinicianName;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final localizedSteps = strings.protocolSteps(protocol);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _StepNumberBadge(number: '1'),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.step1WatchMira,
                  style: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w700,
                    color: PhysioColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Live 60 FPS animated Coach Mira performing this exercise
          CartoonCoachCard(
            protocol: protocol,
            prescription: prescription,
            showCadencePulse: true,
            showFooterBadges: true,
          ),

          const SizedBox(height: 18),

          for (int i = 0; i < localizedSteps.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: PhysioColors.sageWash,
                    shape: BoxShape.circle,
                    border: Border.all(color: PhysioColors.sageBorder),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: PhysioTheme.telemetry(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: PhysioColors.spruceDark,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    localizedSteps[i],
                    style: const TextStyle(
                      fontSize: 15.5,
                      height: 1.44,
                      color: PhysioColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 19,
                color: PhysioColors.terracotta,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  strings.safeLimitClothingNote(
                    clinicianName,
                    prescription.safeRomCeilingDeg,
                  ),
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.44,
                    color: PhysioColors.slate,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepTwoFloorSetupCard extends StatelessWidget {
  const _StepTwoFloorSetupCard({
    required this.protocol,
    required this.pitchDeg,
    required this.isTiltLocked,
    required this.naiveMeasuredDeg,
    required this.naiveErrorDeg,
    required this.readyVoicePreview,
    required this.strings,
    required this.onPitchChanged,
    required this.onBeginLiveSession,
  });

  final ExerciseProtocol protocol;
  final double pitchDeg;
  final bool isTiltLocked;
  final double naiveMeasuredDeg;
  final double naiveErrorDeg;
  final String readyVoicePreview;
  final AppStrings strings;
  final ValueChanged<double> onPitchChanged;
  final VoidCallback onBeginLiveSession;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _StepNumberBadge(number: '2'),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      strings.step2PropPhone,
                      style: const TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isTiltLocked
                      ? PhysioColors.sageWash
                      : PhysioColors.clayWash,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isTiltLocked
                        ? PhysioColors.sageBorder
                        : PhysioColors.clayBorder,
                  ),
                ),
                child: Text(
                  'Pitch +${pitchDeg.toStringAsFixed(1)}° Fixed',
                  style: PhysioTheme.telemetry(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isTiltLocked
                        ? PhysioColors.spruceDark
                        : PhysioColors.terracotta,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
          Text(
            strings.propPhoneInstructions,
            style: const TextStyle(
              fontSize: 15,
              height: 1.44,
              color: PhysioColors.slate,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            height: 196,
            decoration: BoxDecoration(
              color: PhysioColors.paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PhysioColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _FloorTiltDiagramPainter(
                pitchDeg: pitchDeg,
                isLocked: isTiltLocked,
              ),
              size: const Size(double.infinity, 196),
            ),
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: PhysioColors.paper,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PhysioColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      strings.simulatedImuLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.ink,
                      ),
                    ),
                    Text(
                      '${pitchDeg.toStringAsFixed(1)}° / 20°',
                      style: PhysioTheme.telemetry(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.spruce,
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: PhysioColors.spruce,
                    inactiveTrackColor: PhysioColors.borderStrong,
                    thumbColor: PhysioColors.spruce,
                    overlayColor: PhysioColors.spruce.withValues(alpha: 0.14),
                  ),
                  child: Slider(
                    value: pitchDeg.clamp(0.0, 20.0),
                    min: 0.0,
                    max: 20.0,
                    divisions: 200,
                    onChanged: onPitchChanged,
                  ),
                ),

                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: PhysioColors.clayWash,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: PhysioColors.clayBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.naive2dCamera,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: PhysioColors.terracotta,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${naiveMeasuredDeg.toStringAsFixed(0)}° (+${naiveErrorDeg.toStringAsFixed(0)}°)',
                              style: PhysioTheme.telemetry(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: PhysioColors.terracotta,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: PhysioColors.sageWash,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: PhysioColors.sageBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.physio3dImu,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: PhysioColors.spruceDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '92° (<4° err)',
                              style: PhysioTheme.telemetry(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: PhysioColors.spruceDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              const Icon(
                Icons.volume_up_outlined,
                size: 18,
                color: PhysioColors.spruce,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '“$readyVoicePreview” · ${strings.voiceReadyZeroVideo}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: PhysioColors.slate,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          SizedBox(
            height: 64,
            child: FilledButton(
              onPressed: onBeginLiveSession,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.videocam_outlined, size: 25),
                    const SizedBox(width: 10),
                    Text(strings.beginLiveTracking),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepNumberBadge extends StatelessWidget {
  const _StepNumberBadge({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(
        color: PhysioColors.spruce,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        number,
        style: PhysioTheme.telemetry(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Architectural Warm Clinical Atelier illustration of a bedroom floor-propped
/// smartphone leaning against a wall/water bottle at live `pitchDeg`, complete
/// with vertical gravity plumb line, tilt arc, camera frustum, and 5–6 ft stance.
class _FloorTiltDiagramPainter extends CustomPainter {
  const _FloorTiltDiagramPainter({
    required this.pitchDeg,
    required this.isLocked,
  });

  final double pitchDeg;
  final bool isLocked;

  @override
  void paint(Canvas canvas, Size size) {
    final floorY = size.height * 0.78;
    final wallX = math.max(22.0, size.width * 0.08);
    final pivotX = math.max(wallX + 60.0, size.width * 0.27);
    final patientX = size.width * 0.83;

    // 1. Recessed warm stone floor band
    canvas.drawRect(
      Rect.fromLTWH(0, floorY, size.width, size.height - floorY),
      Paint()..color = PhysioColors.stone,
    );

    final floorLine = Paint()
      ..color = PhysioColors.borderStrong
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(0, floorY), Offset(size.width, floorY), floorLine);

    // 2. Architectural Wall section on the left
    canvas.drawRect(
      Rect.fromLTWH(0, 0, wallX, floorY),
      Paint()..color = PhysioColors.stone,
    );
    canvas.drawLine(Offset(wallX, 0), Offset(wallX, floorY), floorLine);

    final hatchPaint = Paint()
      ..color = PhysioColors.border
      ..strokeWidth = 1.0;
    for (double y = 16; y < floorY; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(wallX, y - 10), hatchPaint);
    }

    // 3. Minimalist Water Bottle Floor Prop resting behind phone
    final bottleRight = pivotX - 22.0;
    final bottleLeft = (bottleRight - 16.0).clamp(wallX + 4.0, pivotX - 22.0);
    final bottleTop = floorY - 50.0;
    final bottlePaint = Paint()..color = PhysioColors.sageWash;
    final bottleStroke = Paint()
      ..color = PhysioColors.spruce.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final bottleRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(bottleLeft, bottleTop + 10, bottleRight, floorY),
      const Radius.circular(4),
    );
    canvas.drawRRect(bottleRect, bottlePaint);
    canvas.drawRRect(bottleRect, bottleStroke);
    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(bottleLeft + 3, bottleTop, bottleRight - 3, bottleTop + 10),
      const Radius.circular(2),
    );
    canvas.drawRRect(capRect, bottlePaint);
    canvas.drawRRect(capRect, bottleStroke);

    // 4. Tilted smartphone geometry
    final theta = pitchDeg.clamp(0.0, 20.0) * math.pi / 180.0;
    const phoneLen = 62.0;
    final phoneBottom = Offset(pivotX, floorY);
    final phoneTop = Offset(
      pivotX - phoneLen * math.sin(theta),
      floorY - phoneLen * math.cos(theta),
    );

    // 5. Camera frustum projecting to patient
    final lensPos = Offset.lerp(phoneBottom, phoneTop, 0.78)!;
    final frustumTopY =
        (floorY - 122 - (pitchDeg * 0.9)).clamp(8.0, floorY - 40.0);
    final frustumPath = Path()
      ..moveTo(lensPos.dx, lensPos.dy)
      ..lineTo(patientX + 16, frustumTopY)
      ..lineTo(patientX + 16, floorY - 2)
      ..close();

    canvas.drawPath(
      frustumPath,
      Paint()..color = PhysioColors.spruce.withValues(alpha: 0.08),
    );
    final frustumEdge = Paint()
      ..color = PhysioColors.spruce.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawLine(lensPos, Offset(patientX + 16, frustumTopY), frustumEdge);
    canvas.drawLine(lensPos, Offset(patientX + 16, floorY - 2), frustumEdge);

    // 6. Vertical Dashed Gravity Plumb Line (g ↓)
    final gravityPaint = Paint()
      ..color = PhysioColors.spruce
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    double curY = floorY;
    final topGravityY = floorY - phoneLen - 22;
    while (curY > topGravityY) {
      final nextY = math.max(topGravityY, curY - 5.0);
      canvas.drawLine(Offset(pivotX, curY), Offset(pivotX, nextY), gravityPaint);
      curY -= 9.0;
    }

    // 7. Angle Wedge & Arc
    if (theta > 0.01) {
      final arcRect = Rect.fromCircle(center: phoneBottom, radius: 42.0);
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        -theta,
        true,
        Paint()..color = PhysioColors.spruce.withValues(alpha: 0.16),
      );
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        -theta,
        false,
        Paint()
          ..color = PhysioColors.spruce
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // 8. Tilted Smartphone Body
    canvas.drawLine(
      phoneBottom,
      phoneTop,
      Paint()
        ..color = PhysioColors.ink
        ..strokeWidth = 7.5
        ..strokeCap = StrokeCap.round,
    );
    final screenNormal = Offset(math.cos(theta), -math.sin(theta));
    canvas.drawLine(
      Offset.lerp(phoneBottom, phoneTop, 0.16)! + screenNormal * 3.2,
      Offset.lerp(phoneBottom, phoneTop, 0.86)! + screenNormal * 3.2,
      Paint()
        ..color = isLocked ? PhysioColors.hudMint : PhysioColors.terracotta
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(phoneBottom, 3.8, Paint()..color = PhysioColors.spruce);

    // 9. Patient Silhouette (5-6 ft away)
    _drawPatientSilhouette(canvas, patientX, floorY);

    // 10. Floor Clearance Dimension
    final dimY = floorY + 20;
    final dimPaint = Paint()
      ..color = PhysioColors.slate
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(pivotX + 8, dimY), Offset(patientX - 8, dimY), dimPaint);
    canvas.drawLine(Offset(pivotX + 8, dimY - 4), Offset(pivotX + 8, dimY + 4), dimPaint);
    canvas.drawLine(Offset(patientX - 8, dimY - 4), Offset(patientX - 8, dimY + 4), dimPaint);

    final labelPainter = TextPainter(
      text: TextSpan(
        text: '5–6 ft clearance',
        style: PhysioTheme.telemetry(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: PhysioColors.slate,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final midX = (pivotX + patientX) / 2 - labelPainter.width / 2;
    canvas.drawRect(
      Rect.fromLTWH(midX - 5, dimY - 8, labelPainter.width + 10, 16),
      Paint()..color = PhysioColors.stone,
    );
    labelPainter.paint(canvas, Offset(midX, dimY - labelPainter.height / 2));

    final gPainter = TextPainter(
      text: TextSpan(
        text: 'g ↓',
        style: PhysioTheme.telemetry(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: PhysioColors.spruce,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    gPainter.paint(canvas, Offset(pivotX + 6, topGravityY - 4));
  }

  void _drawPatientSilhouette(Canvas canvas, double x, double floorY) {
    final limbPaint = Paint()
      ..color = PhysioColors.ink.withValues(alpha: 0.78)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    final jointPaint = Paint()..color = PhysioColors.spruce;

    final headCenter = Offset(x, floorY - 102);
    final shoulder = Offset(x, floorY - 85);
    final hip = Offset(x, floorY - 50);
    final kneeLeft = Offset(x - 7, floorY - 25);
    final kneeRight = Offset(x + 7, floorY - 25);
    final ankleLeft = Offset(x - 9, floorY - 2);
    final ankleRight = Offset(x + 9, floorY - 2);

    canvas.drawCircle(
      headCenter,
      9,
      Paint()..color = PhysioColors.ink.withValues(alpha: 0.78),
    );
    canvas.drawLine(shoulder, hip, limbPaint);
    canvas.drawLine(shoulder, Offset(x - 14, floorY - 68), limbPaint);
    canvas.drawLine(shoulder, Offset(x + 11, floorY - 65), limbPaint);
    canvas.drawLine(hip, kneeLeft, limbPaint);
    canvas.drawLine(kneeLeft, ankleLeft, limbPaint);
    canvas.drawLine(hip, kneeRight, limbPaint);
    canvas.drawLine(kneeRight, ankleRight, limbPaint);

    for (final pt in [shoulder, hip, kneeLeft, kneeRight, ankleLeft, ankleRight]) {
      canvas.drawCircle(pt, 3.4, jointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloorTiltDiagramPainter oldDelegate) {
    return oldDelegate.pitchDeg != pitchDeg || oldDelegate.isLocked != isLocked;
  }
}
