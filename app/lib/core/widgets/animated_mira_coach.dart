import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n/app_strings.dart';
import '../models/protocol_models.dart';
import '../theme/physio_theme.dart';

/// Smooth 60 FPS articulated 2D cartoon Coach Mira actually performing each of
/// the 6 locked orthopedic rehab protocols in Warm Clinical Atelier style.
class AnimatedMiraCoach extends StatefulWidget {
  const AnimatedMiraCoach({
    super.key,
    required this.protocol,
    this.playing = true,
    this.compact = false,
    this.showPhasePill = true,
    this.holdSecondsOverride,
    this.language = SupportedLanguage.en,
  });

  final ExerciseProtocol protocol;
  final bool playing;
  final bool compact;
  final bool showPhasePill;
  final double? holdSecondsOverride;
  final SupportedLanguage language;

  @override
  State<AnimatedMiraCoach> createState() => _AnimatedMiraCoachState();
}

class _AnimatedMiraCoachState extends State<AnimatedMiraCoach>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration _cycleDurationFor(String protocolId) {
    return switch (protocolId) {
      'single_leg_stance' => const Duration(milliseconds: 5600),
      'terminal_knee_extension' => const Duration(milliseconds: 4800),
      'glute_bridge' => const Duration(milliseconds: 4800),
      _ => const Duration(milliseconds: 4200),
    };
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _cycleDurationFor(widget.protocol.protocolId),
    );
    if (widget.playing) {
      _controller.repeat();
    } else {
      _controller.value = 0.48; // Resting nicely at peak hold posture
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedMiraCoach oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.protocol.protocolId != widget.protocol.protocolId) {
      _controller.duration = _cycleDurationFor(widget.protocol.protocolId);
      if (widget.playing) {
        _controller.repeat();
      }
    }
    if (oldWidget.playing != widget.playing) {
      if (widget.playing) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Maps linear animation time `t` in [0, 1] into smooth kinematic progress
  /// `progress` in [0, 1] plus an elder-friendly phase label.
  ({double progress, String phaseLabel, bool isHold, double holdFraction})
      _evaluateCycle(double t) {
    final s = AppStrings.of(widget.language);
    final holdSec =
        widget.holdSecondsOverride ?? widget.protocol.holdDurationSec;
    final holdText = holdSec == holdSec.truncateToDouble()
        ? '${holdSec.toStringAsFixed(0)}s'
        : '${holdSec.toStringAsFixed(1)}s';

    if (t < 0.34) {
      final local = Curves.easeInOutCubic.transform(t / 0.34);
      return (
        progress: local,
        phaseLabel: s.animationEccentricLabel(widget.protocol.protocolId),
        isHold: false,
        holdFraction: 0.0,
      );
    } else if (t < 0.66) {
      final holdFrac = ((t - 0.34) / 0.32).clamp(0.0, 1.0);
      return (
        progress: 1.0,
        phaseLabel: s.animationHoldLabel(holdText),
        isHold: true,
        holdFraction: holdFrac,
      );
    } else if (t < 0.93) {
      final local = 1.0 - Curves.easeInOutCubic.transform((t - 0.66) / 0.27);
      return (
        progress: local,
        phaseLabel: s.animationReturnLabel(widget.protocol.protocolId),
        isHold: false,
        holdFraction: 0.0,
      );
    } else {
      return (
        progress: 0.0,
        phaseLabel: s.animationBreatheReset,
        isHold: false,
        holdFraction: 0.0,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final state = _evaluateCycle(_controller.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MiraExercisePainter(
                  protocolId: widget.protocol.protocolId,
                  progress: state.progress,
                  isHold: state.isHold,
                  holdFraction: state.holdFraction,
                  breath: math.sin(_controller.value * math.pi * 2),
                ),
              ),
            ),
            if (widget.showPhasePill)
              Positioned(
                bottom: widget.compact ? 4 : 6,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 9 : 12,
                    vertical: widget.compact ? 4 : 5,
                  ),
                  decoration: BoxDecoration(
                    color: state.isHold
                        ? PhysioColors.spruce
                        : PhysioColors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: state.isHold
                          ? PhysioColors.spruceDark
                          : PhysioColors.borderStrong,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: state.isHold
                              ? PhysioColors.hudMint
                              : PhysioColors.spruce,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        state.phaseLabel,
                        style: TextStyle(
                          fontSize: widget.compact ? 11 : 12.5,
                          fontWeight: FontWeight.w700,
                          color: state.isHold ? Colors.white : PhysioColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Hand-crafted Warm Clinical Atelier 2D cartoon vector renderer for Coach Mira.
class _MiraExercisePainter extends CustomPainter {
  const _MiraExercisePainter({
    required this.protocolId,
    required this.progress,
    required this.isHold,
    required this.holdFraction,
    required this.breath,
  });

  final String protocolId;
  final double progress;
  final bool isHold;
  final double holdFraction;
  final double breath;

  // Coach Mira locked editorial studio palette
  static const Color _skin = Color(0xFFC98456);
  static const Color _skinShadow = Color(0xFFB36E42);
  static const Color _hair = Color(0xFF2B2421);
  static const Color _tunic = Color(0xFF11644D);
  static const Color _tunicDark = Color(0xFF0C4D3B);
  static const Color _pants = Color(0xFFE3DDD1);
  static const Color _pantsShadow = Color(0xFFD0C9BA);
  static const Color _shoe = Color(0xFFFFFFFF);
  static const Color _outline = Color(0xFF2F2D2A);
  static const Color _wood = Color(0xFFE6C59E);
  static const Color _woodDark = Color(0xFFCBA478);
  static const Color _mat = Color(0xFFB9D7C8);
  static const Color _shadow = Color(0xFFE9E4D9);

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    if (unit < 20) return;

    // Normalize coordinate space to centered 220x220 artboard
    final scale = unit / 220.0;
    canvas.save();
    canvas.translate(
      (size.width - 220.0 * scale) / 2,
      (size.height - 220.0 * scale) / 2 - 4.0 * scale,
    );
    canvas.scale(scale);

    switch (protocolId) {
      case 'mini_box_squat':
        _paintMiniBoxSquat(canvas);
      case 'terminal_knee_extension':
        _paintTerminalKneeExtension(canvas);
      case 'shoulder_abduction':
        _paintShoulderAbduction(canvas);
      case 'glute_bridge':
        _paintGluteBridge(canvas);
      case 'standing_hip_abduction':
        _paintStandingHipAbduction(canvas);
      case 'single_leg_stance':
        _paintSingleLegStance(canvas);
      default:
        _paintMiniBoxSquat(canvas);
    }

    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // 1. MINI / BOX SQUAT (3/4 Side View with Light-Wood Rehab Box)
  // ---------------------------------------------------------------------------
  void _paintMiniBoxSquat(Canvas canvas) {
    const floorY = 186.0;
    final p = progress;

    // Ground shadow
    _drawGroundShadow(canvas, const Offset(108, floorY + 2), 68, 11);

    // Light-wood rehab box behind Mira
    _drawWoodBox(canvas, const Rect.fromLTWH(46, 138, 48, 46));

    // Articulated kinematics
    const ankleBack = Offset(115, floorY - 8);
    const ankleFront = Offset(128, floorY - 6);

    final kneeFront = Offset(131 + p * 12, 138 + p * 10);
    final kneeBack = Offset(118 + p * 11, 137 + p * 10);

    final hip = Offset(110 - p * 27, 106 + p * 27);
    final shoulder = Offset(112 - p * 11, 56 + p * 23 + breath * 0.8);
    final headCenter = Offset(shoulder.dx + 4 + p * 3, shoulder.dy - 21);

    // Counter-balance arms swing gently forward as Mira squats
    final armAngle = _lerp(1.42, 0.14, p); // downward -> forward
    final elbowFront = shoulder + Offset(math.cos(armAngle) * 24, math.sin(armAngle) * 24);
    final handFront = elbowFront + Offset(math.cos(armAngle - 0.12) * 22, math.sin(armAngle - 0.12) * 22);
    final elbowBack = shoulder + Offset(math.cos(armAngle + 0.08) * 22 + 5, math.sin(armAngle + 0.08) * 22 - 2);
    final handBack = elbowBack + Offset(math.cos(armAngle - 0.06) * 20, math.sin(armAngle - 0.06) * 20);

    // Back arm
    _drawCapsuleLimb(canvas, shoulder + const Offset(4, 2), elbowBack, 9.5, _skinShadow);
    _drawCapsuleLimb(canvas, elbowBack, handBack, 8.2, _skinShadow);

    // Back leg
    _drawCapsuleLimb(canvas, hip + const Offset(-4, 0), kneeBack, 13, _pantsShadow);
    _drawCapsuleLimb(canvas, kneeBack, ankleBack, 11, _pantsShadow);
    _drawSideShoe(canvas, ankleBack, facingRight: true, back: true);

    // Front leg
    _drawCapsuleLimb(canvas, hip, kneeFront, 14, _pants);
    _drawCapsuleLimb(canvas, kneeFront, ankleFront, 11.5, _pants);
    _drawSideShoe(canvas, ankleFront, facingRight: true);

    // Torso tunic
    _drawTunicTorso(canvas, shoulder, hip, widthTop: 22, widthBottom: 25);

    // Head (side-3/4 profile facing right)
    _drawSideHead(canvas, headCenter, facingRight: true);

    // Front sleeve & arm
    _drawCapsuleLimb(canvas, shoulder, elbowFront, 10.5, _skin);
    _drawCapsuleLimb(canvas, shoulder, _lerpOffset(shoulder, elbowFront, 0.5), 12, _tunic);
    _drawCapsuleLimb(canvas, elbowFront, handFront, 8.5, _skin);

    // Live spruce knee depth motion arc & hold halo
    _drawCurvedArrow(
      canvas,
      center: Offset(kneeFront.dx + 12, kneeFront.dy - 6),
      radius: 26,
      startAngle: -0.7,
      sweepAngle: 1.05,
    );
    _drawTargetJointRing(canvas, kneeFront, active: isHold || p > 0.75);
  }

  // ---------------------------------------------------------------------------
  // 2. TERMINAL KNEE EXTENSION (Side View Seated on Light-Wood Rehab Chair)
  // ---------------------------------------------------------------------------
  void _paintTerminalKneeExtension(Canvas canvas) {
    const floorY = 188.0;
    final p = progress;

    _drawGroundShadow(canvas, const Offset(106, floorY + 2), 70, 10);

    // Minimal light-wood chair (side profile facing right)
    _drawSideChair(canvas, seatLeft: 56, seatY: 128, seatWidth: 56, floorY: floorY);

    const hip = Offset(86, 120);
    final shoulder = Offset(81, 68 + breath * 0.7);
    final headCenter = Offset(85, 46 + breath * 0.7);

    // Supporting planted leg (back)
    const kneePlant = Offset(122, 124);
    const anklePlant = Offset(120, floorY - 7);
    _drawCapsuleLimb(canvas, hip + const Offset(-3, 2), kneePlant, 13, _pantsShadow);
    _drawCapsuleLimb(canvas, kneePlant, anklePlant, 11, _pantsShadow);
    _drawSideShoe(canvas, anklePlant, facingRight: true, back: true);

    // Active extending front leg (knee stays steady, shin extends 90° -> 180°)
    const kneeActive = Offset(126, 121);
    final shinAngle = _lerp(math.pi * 0.48, 0.02, p); // downward -> horizontal straight
    final ankleActive = kneeActive + Offset(math.cos(shinAngle) * 52, math.sin(shinAngle) * 52);

    _drawCapsuleLimb(canvas, hip, kneeActive, 14.5, _pants);
    _drawCapsuleLimb(canvas, kneeActive, ankleActive, 11.5, _pants);
    _drawSideShoe(canvas, ankleActive, facingRight: true, angle: shinAngle - math.pi / 2 + 0.12);

    // Upright torso tunic
    _drawTunicTorso(canvas, shoulder, hip, widthTop: 22, widthBottom: 24);
    _drawSideHead(canvas, headCenter, facingRight: true);

    // Arm resting calmly on chair seat edge
    final elbow = Offset(83, 98);
    const hand = Offset(94, 124);
    _drawCapsuleLimb(canvas, shoulder, elbow, 10, _skin);
    _drawCapsuleLimb(canvas, shoulder, _lerpOffset(shoulder, elbow, 0.55), 12, _tunic);
    _drawCapsuleLimb(canvas, elbow, hand, 8.5, _skin);

    // Smooth extension arc above knee & straight alignment glow on hold
    _drawCurvedArrow(
      canvas,
      center: kneeActive,
      radius: 36,
      startAngle: 0.9,
      sweepAngle: -0.95,
    );
    _drawTargetJointRing(canvas, kneeActive, active: isHold || p > 0.85);
  }

  // ---------------------------------------------------------------------------
  // 3. SHOULDER ABDUCTION (Front View — Mirroring Patient's Right Arm)
  // ---------------------------------------------------------------------------
  void _paintShoulderAbduction(Canvas canvas) {
    const floorY = 188.0;
    final p = progress;

    _drawGroundShadow(canvas, const Offset(102, floorY + 2), 54, 10);

    const hipLeft = Offset(91, 114);
    const hipRight = Offset(113, 114);
    final shoulderLeft = Offset(85, 68 + breath * 0.6);
    final shoulderRight = Offset(119, 68 + breath * 0.6); // stays level (no shrug!)
    final headCenter = Offset(102, 44 + breath * 0.6);

    // Legs standing comfortably shoulder-width
    const kneeL = Offset(91, 148);
    const kneeR = Offset(113, 148);
    const ankleL = Offset(90, floorY - 7);
    const ankleR = Offset(114, floorY - 7);

    _drawCapsuleLimb(canvas, hipLeft, kneeL, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeL, ankleL, 11.5, _pants);
    _drawFrontShoe(canvas, ankleL);

    _drawCapsuleLimb(canvas, hipRight, kneeR, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeR, ankleR, 11.5, _pants);
    _drawFrontShoe(canvas, ankleR);

    // Relaxed resting left arm
    final elbowL = shoulderLeft + const Offset(-7, 25);
    final handL = elbowL + const Offset(-2, 23);
    _drawCapsuleLimb(canvas, shoulderLeft, elbowL, 9.5, _skin);
    _drawCapsuleLimb(canvas, elbowL, handL, 8.2, _skin);

    // Active abducting arm (glides smoothly from side 80° down to horizontal -4°)
    final armAngle = _lerp(1.36, -0.06, p);
    final elbowR = shoulderRight + Offset(math.cos(armAngle) * 26, math.sin(armAngle) * 26);
    final handR = elbowR + Offset(math.cos(armAngle - 0.04) * 25, math.sin(armAngle - 0.04) * 25);

    // Dotted spruce abduction range arc underneath arm
    _drawDottedArc(
      canvas,
      center: shoulderRight,
      radius: 40,
      startAngle: 1.32,
      sweepAngle: -1.32,
    );

    _drawCapsuleLimb(canvas, shoulderRight, elbowR, 9.5, _skin);
    _drawCapsuleLimb(canvas, elbowR, handR, 8.2, _skin);

    // Front tunic torso + sleeves
    _drawFrontTunic(canvas, shoulderLeft, shoulderRight, hipLeft, hipRight);
    _drawCapsuleLimb(canvas, shoulderLeft, _lerpOffset(shoulderLeft, elbowL, 0.45), 11.5, _tunic);
    _drawCapsuleLimb(canvas, shoulderRight, _lerpOffset(shoulderRight, elbowR, 0.48), 11.5, _tunic);

    // Warm smiling front head
    _drawFrontHead(canvas, headCenter);

    _drawTargetJointRing(canvas, shoulderRight, active: isHold || p > 0.8);
  }

  // ---------------------------------------------------------------------------
  // 4. GLUTE BRIDGE (Side Profile on Soft Sage Yoga Mat)
  // ---------------------------------------------------------------------------
  void _paintGluteBridge(Canvas canvas) {
    const matY = 160.0;
    final p = progress;

    // Thin soft sage yoga mat
    final matRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, matY, 180, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(matRect, Paint()..color = _mat);
    canvas.drawRRect(
      matRect,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Head & upper back grounded on mat
    const headCenter = Offset(44, matY - 12);
    const shoulder = Offset(72, matY - 9);
    const ankleBack = Offset(164, matY - 5);
    const ankleFront = Offset(172, matY - 4);

    // Hips lift cleanly from resting on mat to straight shoulder-hip-knee line
    final hip = Offset(112 + p * 3, _lerp(matY - 9, matY - 38, p));
    final kneeFront = Offset(153, _lerp(matY - 44, matY - 62, p));
    final kneeBack = kneeFront + const Offset(-7, -1);

    // Back leg
    _drawCapsuleLimb(canvas, hip + const Offset(-3, -1), kneeBack, 12.5, _pantsShadow);
    _drawCapsuleLimb(canvas, kneeBack, ankleBack, 11, _pantsShadow);
    _drawSideShoe(canvas, ankleBack, facingRight: true, back: true);

    // Front leg
    _drawCapsuleLimb(canvas, hip, kneeFront, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeFront, ankleFront, 11.5, _pants);
    _drawSideShoe(canvas, ankleFront, facingRight: true);

    // Torso tunic connecting grounded shoulder -> lifted hip
    _drawTunicTorso(canvas, shoulder, hip, widthTop: 18, widthBottom: 21);

    // Arm resting calmly along mat
    const hand = Offset(124, matY - 4);
    _drawCapsuleLimb(canvas, shoulder + const Offset(2, 3), hand, 8.2, _skin);
    _drawCapsuleLimb(canvas, shoulder + const Offset(2, 3), const Offset(88, matY - 4), 10.5, _tunic);

    // Supine head facing upward
    _drawSupineHead(canvas, headCenter);

    // Clinical spruce shoulder-hip-knee straight alignment guide line!
    final linePaint = Paint()
      ..color = PhysioColors.spruce.withValues(alpha: isHold ? 0.95 : 0.45 + p * 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    _drawDashedLine(canvas, shoulder, kneeFront, linePaint);

    for (final pt in [shoulder, hip, kneeFront]) {
      canvas.drawCircle(pt, 3.6, Paint()..color = PhysioColors.spruce);
      canvas.drawCircle(
        pt,
        3.6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    _drawTargetJointRing(canvas, hip, active: isHold || p > 0.8);
  }

  // ---------------------------------------------------------------------------
  // 5. STANDING HIP ABDUCTION (Front View with Light-Wood Chair Support)
  // ---------------------------------------------------------------------------
  void _paintStandingHipAbduction(Canvas canvas) {
    const floorY = 188.0;
    final p = progress;

    _drawGroundShadow(canvas, const Offset(56, floorY + 2), 26, 8);
    _drawGroundShadow(canvas, const Offset(116, floorY + 2), 40, 9);

    // Light-wood support chair on viewer's left
    _drawSideChair(canvas, seatLeft: 32, seatY: 138, seatWidth: 40, floorY: floorY, facingRight: false);

    // Upright vertical spine (zero lateral torso lean!)
    const hipLeft = Offset(104, 112);
    const hipRight = Offset(124, 112);
    final shoulderLeft = Offset(98, 66 + breath * 0.5);
    final shoulderRight = Offset(130, 66 + breath * 0.5);
    final headCenter = Offset(114, 42 + breath * 0.5);

    // Standing left leg
    const kneeL = Offset(104, 148);
    const ankleL = Offset(104, floorY - 7);
    _drawCapsuleLimb(canvas, hipLeft, kneeL, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeL, ankleL, 11.5, _pants);
    _drawFrontShoe(canvas, ankleL);

    // Active abducting straight right leg (0° -> 38° out to viewer's right)
    final legAngle = _lerp(math.pi * 0.5, math.pi * 0.5 - 0.64, p);
    final kneeR = hipRight + Offset(math.cos(legAngle) * 35, math.sin(legAngle) * 35);
    final ankleR = hipRight + Offset(math.cos(legAngle) * 69, math.sin(legAngle) * 69);

    // Curved spruce lift arrow underneath active leg
    _drawCurvedArrow(
      canvas,
      center: hipRight,
      radius: 56,
      startAngle: 1.48,
      sweepAngle: -0.62,
    );

    _drawCapsuleLimb(canvas, hipRight, kneeR, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeR, ankleR, 11.5, _pants);
    _drawFrontShoe(canvas, ankleR, angle: legAngle - math.pi / 2);

    // Right arm resting fingertip lightly on chair back; left hand on hip
    const chairTop = Offset(72, 102);
    final elbowChair = Offset(86, 86);
    _drawCapsuleLimb(canvas, shoulderLeft, elbowChair, 9.2, _skin);
    _drawCapsuleLimb(canvas, elbowChair, chairTop, 8.2, _skin);

    final elbowHip = shoulderRight + const Offset(13, 20);
    final handHip = hipRight + const Offset(6, -3);
    _drawCapsuleLimb(canvas, shoulderRight, elbowHip, 9.2, _skin);
    _drawCapsuleLimb(canvas, elbowHip, handHip, 8.2, _skin);

    // Front tunic & sleeves
    _drawFrontTunic(canvas, shoulderLeft, shoulderRight, hipLeft, hipRight);
    _drawCapsuleLimb(canvas, shoulderLeft, _lerpOffset(shoulderLeft, elbowChair, 0.5), 11.5, _tunic);
    _drawCapsuleLimb(canvas, shoulderRight, _lerpOffset(shoulderRight, elbowHip, 0.5), 11.5, _tunic);

    _drawFrontHead(canvas, headCenter);
    _drawTargetJointRing(canvas, hipRight, active: isHold || p > 0.8);
  }

  // ---------------------------------------------------------------------------
  // 6. SINGLE-LEG STANCE (Front View Balance Hold with Spruce Plumb Line)
  // ---------------------------------------------------------------------------
  void _paintSingleLegStance(Canvas canvas) {
    const floorY = 188.0;
    final p = progress;

    _drawGroundShadow(canvas, const Offset(96, floorY + 2), 38, 9);
    _drawGroundShadow(canvas, const Offset(164, floorY + 2), 26, 8);

    // Calm vertical balance plumb line behind posture
    final plumbPaint = Paint()
      ..color = PhysioColors.spruce.withValues(alpha: isHold ? 0.65 : 0.32)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(114, 24), const Offset(114, floorY), plumbPaint);

    // Light-wood chair on viewer's right for elder safety
    _drawSideChair(canvas, seatLeft: 146, seatY: 138, seatWidth: 40, floorY: floorY, facingRight: true);

    const hipLeft = Offset(86, 112);
    const hipRight = Offset(106, 112);
    final shoulderLeft = Offset(80, 66 + breath * 0.45);
    final shoulderRight = Offset(112, 66 + breath * 0.45);
    final headCenter = Offset(96, 42 + breath * 0.45);

    // Stance leg (viewer's right — grounded & steady)
    const kneeStance = Offset(104, 148);
    const ankleStance = Offset(103, floorY - 7);
    _drawCapsuleLimb(canvas, hipRight, kneeStance, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeStance, ankleStance, 11.5, _pants);
    _drawFrontShoe(canvas, ankleStance);

    // Lifted balance foot (viewer's left — lifts smoothly off floor)
    final kneeLift = Offset(84 - p * 4, _lerp(148, 138, p));
    final ankleLift = Offset(85 - p * 2, _lerp(floorY - 7, floorY - 30, p));
    _drawCapsuleLimb(canvas, hipLeft, kneeLift, 13.5, _pants);
    _drawCapsuleLimb(canvas, kneeLift, ankleLift, 11.5, _pants);
    _drawFrontShoe(canvas, ankleLift);

    // Arms: viewer-left relaxed for balance, viewer-right hovering near chair back
    final elbowL = shoulderLeft + Offset(-10 - p * 4, 23);
    final handL = elbowL + Offset(-4 - p * 3, 22);
    _drawCapsuleLimb(canvas, shoulderLeft, elbowL, 9.2, _skin);
    _drawCapsuleLimb(canvas, elbowL, handL, 8.2, _skin);

    final elbowR = shoulderRight + const Offset(15, 19);
    const handR = Offset(146, 100);
    _drawCapsuleLimb(canvas, shoulderRight, elbowR, 9.2, _skin);
    _drawCapsuleLimb(canvas, elbowR, handR, 8.2, _skin);

    // Front tunic & sleeves
    _drawFrontTunic(canvas, shoulderLeft, shoulderRight, hipLeft, hipRight);
    _drawCapsuleLimb(canvas, shoulderLeft, _lerpOffset(shoulderLeft, elbowL, 0.5), 11.5, _tunic);
    _drawCapsuleLimb(canvas, shoulderRight, _lerpOffset(shoulderRight, elbowR, 0.5), 11.5, _tunic);

    _drawFrontHead(canvas, headCenter);

    // Calm balance hold progress halo around lifted ankle when balancing
    if (isHold || p > 0.7) {
      final haloRect = Rect.fromCircle(center: ankleStance, radius: 18);
      canvas.drawArc(
        haloRect,
        -math.pi / 2,
        math.pi * 2 * (isHold ? (0.2 + holdFraction * 0.8) : 0.2),
        false,
        Paint()
          ..color = PhysioColors.spruce
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // SHARED WARM EDITORIAL CHARACTER PRIMITIVES
  // ---------------------------------------------------------------------------
  void _drawGroundShadow(Canvas canvas, Offset center, double rx, double ry) {
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
      Paint()..color = _shadow,
    );
  }

  void _drawCapsuleLimb(
    Canvas canvas,
    Offset a,
    Offset b,
    double thickness,
    Color fill,
  ) {
    // Outline pass
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = _outline
        ..strokeWidth = thickness + 3.0
        ..strokeCap = StrokeCap.round,
    );
    // Fill pass
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = fill
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawTunicTorso(
    Canvas canvas,
    Offset shoulder,
    Offset hip, {
    required double widthTop,
    required double widthBottom,
  }) {
    final dx = hip.dx - shoulder.dx;
    final dy = hip.dy - shoulder.dy;
    final len = math.max(1.0, math.sqrt(dx * dx + dy * dy));
    final nx = -dy / len;
    final ny = dx / len;

    final path = Path()
      ..moveTo(shoulder.dx + nx * (widthTop * 0.55), shoulder.dy + ny * (widthTop * 0.55))
      ..lineTo(shoulder.dx - nx * (widthTop * 0.55), shoulder.dy - ny * (widthTop * 0.55))
      ..lineTo(hip.dx - nx * (widthBottom * 0.55), hip.dy - ny * (widthBottom * 0.55))
      ..quadraticBezierTo(
        hip.dx + (dx / len) * 6,
        hip.dy + (dy / len) * 6,
        hip.dx + nx * (widthBottom * 0.55),
        hip.dy + ny * (widthBottom * 0.55),
      )
      ..close();

    canvas.drawPath(path, Paint()..color = _tunic);
    canvas.drawPath(
      path,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawFrontTunic(
    Canvas canvas,
    Offset sL,
    Offset sR,
    Offset hL,
    Offset hR,
  ) {
    final path = Path()
      ..moveTo(sL.dx - 2, sL.dy - 2)
      ..quadraticBezierTo((sL.dx + sR.dx) / 2, sL.dy + 4, sR.dx + 2, sR.dy - 2)
      ..lineTo(hR.dx + 6, hR.dy + 3)
      ..quadraticBezierTo((hL.dx + hR.dx) / 2, hL.dy + 7, hL.dx - 6, hL.dy + 3)
      ..close();

    canvas.drawPath(path, Paint()..color = _tunic);
    canvas.drawPath(
      path,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );

    // Subtle V-neck collar detail
    final midX = (sL.dx + sR.dx) / 2;
    final neckPath = Path()
      ..moveTo(midX - 6, sL.dy - 1)
      ..lineTo(midX, sL.dy + 7)
      ..lineTo(midX + 6, sR.dy - 1);
    canvas.drawPath(
      neckPath,
      Paint()
        ..color = _tunicDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawFrontHead(Canvas canvas, Offset center) {
    // Neck
    _drawCapsuleLimb(canvas, center + const Offset(0, 12), center + const Offset(0, 22), 9, _skin);

    // Low bun behind hair
    canvas.drawCircle(center + const Offset(-12, 8), 8, Paint()..color = _hair);
    canvas.drawCircle(
      center + const Offset(-12, 8),
      8,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Hair silhouette
    canvas.drawCircle(center + const Offset(0, -2), 16.5, Paint()..color = _hair);

    // Warm face oval
    final faceRect = Rect.fromCenter(center: center + const Offset(0, 1), width: 25, height: 28);
    canvas.drawOval(faceRect, Paint()..color = _skin);
    canvas.drawOval(
      faceRect,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Parted hair bangs
    final hairPath = Path()
      ..moveTo(center.dx - 13, center.dy - 1)
      ..quadraticBezierTo(center.dx - 6, center.dy - 12, center.dx + 1, center.dy - 9)
      ..quadraticBezierTo(center.dx + 9, center.dy - 12, center.dx + 13, center.dy - 1)
      ..quadraticBezierTo(center.dx + 14, center.dy - 17, center.dx, center.dy - 17)
      ..quadraticBezierTo(center.dx - 14, center.dy - 17, center.dx - 13, center.dy - 1)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = _hair);

    // Friendly warm eyes & gentle smile
    canvas.drawCircle(center + const Offset(-4.5, 0), 1.6, Paint()..color = _outline);
    canvas.drawCircle(center + const Offset(4.5, 0), 1.6, Paint()..color = _outline);
    canvas.drawArc(
      Rect.fromCenter(center: center + const Offset(0, 5.5), width: 9, height: 6),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSideHead(Canvas canvas, Offset center, {bool facingRight = true}) {
    final dir = facingRight ? 1.0 : -1.0;

    // Neck
    _drawCapsuleLimb(canvas, center + Offset(-2 * dir, 10), center + Offset(-2 * dir, 21), 8.5, _skin);

    // Ponytail / low bun at back
    final bunCenter = center + Offset(-15 * dir, 5);
    canvas.drawCircle(bunCenter, 7.5, Paint()..color = _hair);
    canvas.drawCircle(
      bunCenter,
      7.5,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Face
    canvas.drawCircle(center, 14, Paint()..color = _skin);
    canvas.drawCircle(
      center,
      14,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Hair cap covering top & back
    final hairPath = Path()
      ..addArc(
        Rect.fromCircle(center: center, radius: 14.8),
        facingRight ? math.pi * 0.65 : -math.pi * 0.25,
        math.pi * 1.18,
      )
      ..close();
    canvas.drawPath(hairPath, Paint()..color = _hair);

    // Eye & warm smile
    canvas.drawCircle(center + Offset(6.5 * dir, -1), 1.6, Paint()..color = _outline);
    canvas.drawArc(
      Rect.fromCenter(center: center + Offset(6 * dir, 5), width: 7, height: 5),
      facingRight ? 0.1 : 0.4,
      math.pi * 0.7,
      false,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSupineHead(Canvas canvas, Offset center) {
    // Low bun resting cleanly on mat
    canvas.drawCircle(center + const Offset(-15, 2), 7, Paint()..color = _hair);
    canvas.drawCircle(center, 13, Paint()..color = _skin);
    canvas.drawCircle(
      center,
      13,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final hairPath = Path()
      ..addArc(Rect.fromCircle(center: center, radius: 13.5), math.pi * 0.45, math.pi * 1.05)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = _hair);
    canvas.drawCircle(center + const Offset(3, -5), 1.5, Paint()..color = _outline);
  }

  void _drawSideShoe(
    Canvas canvas,
    Offset ankle, {
    bool facingRight = true,
    bool back = false,
    double angle = 0.0,
  }) {
    canvas.save();
    canvas.translate(ankle.dx, ankle.dy);
    canvas.rotate(angle);
    final dir = facingRight ? 1.0 : -1.0;
    final rect = RRect.fromRectAndCorners(
      Rect.fromLTWH(dir > 0 ? -7 : -17, -1, 24, 11),
      topLeft: const Radius.circular(5),
      topRight: const Radius.circular(7),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = back ? const Color(0xFFF1EFEA) : _shoe);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();
  }

  void _drawFrontShoe(Canvas canvas, Offset ankle, {double angle = 0.0}) {
    canvas.save();
    canvas.translate(ankle.dx, ankle.dy);
    canvas.rotate(angle);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-8, -1, 16, 11),
      const Radius.circular(5),
    );
    canvas.drawRRect(rect, Paint()..color = _shoe);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();
  }

  void _drawWoodBox(Canvas canvas, Rect rect) {
    final fill = Paint()..color = _wood;
    final dark = Paint()..color = _woodDark;
    final stroke = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;

    // Legs
    canvas.drawRect(Rect.fromLTWH(rect.left + 4, rect.top + 10, 8, rect.height - 10), dark);
    canvas.drawRect(Rect.fromLTWH(rect.left + 4, rect.top + 10, 8, rect.height - 10), stroke);
    canvas.drawRect(Rect.fromLTWH(rect.right - 12, rect.top + 10, 8, rect.height - 10), dark);
    canvas.drawRect(Rect.fromLTWH(rect.right - 12, rect.top + 10, 8, rect.height - 10), stroke);

    // Top plank
    final topRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rect.left, rect.top, rect.width, 11),
      const Radius.circular(3),
    );
    canvas.drawRRect(topRect, fill);
    canvas.drawRRect(topRect, stroke);
  }

  void _drawSideChair(
    Canvas canvas, {
    required double seatLeft,
    required double seatY,
    required double seatWidth,
    required double floorY,
    bool facingRight = true,
  }) {
    final stroke = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final woodPaint = Paint()..color = _wood;

    final backX = facingRight ? seatLeft + 5 : seatLeft + seatWidth - 5;
    final frontX = facingRight ? seatLeft + seatWidth - 6 : seatLeft + 6;

    // Legs
    _drawCapsuleLimb(canvas, Offset(backX, seatY + 4), Offset(backX - (facingRight ? 3 : -3), floorY - 2), 4.5, _woodDark);
    _drawCapsuleLimb(canvas, Offset(frontX, seatY + 4), Offset(frontX + (facingRight ? 2 : -2), floorY - 2), 4.5, _wood);

    // Backrest post
    _drawCapsuleLimb(canvas, Offset(backX, seatY), Offset(backX - (facingRight ? 4 : -4), seatY - 40), 5.0, _wood);

    // Seat plank
    final seat = RRect.fromRectAndRadius(
      Rect.fromLTWH(seatLeft, seatY - 3, seatWidth, 8),
      const Radius.circular(3),
    );
    canvas.drawRRect(seat, woodPaint);
    canvas.drawRRect(seat, stroke);
  }

  void _drawCurvedArrow(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double startAngle,
    required double sweepAngle,
  }) {
    final paint = Paint()
      ..color = PhysioColors.spruce.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );

    final endAngle = startAngle + sweepAngle;
    final tip = center + Offset(math.cos(endAngle) * radius, math.sin(endAngle) * radius);
    final tangent = endAngle + (sweepAngle >= 0 ? math.pi / 2 : -math.pi / 2);
    final p1 = tip + Offset(math.cos(tangent - 2.55) * 6.5, math.sin(tangent - 2.55) * 6.5);
    final p2 = tip + Offset(math.cos(tangent + 2.55) * 6.5, math.sin(tangent + 2.55) * 6.5);
    canvas.drawLine(tip, p1, paint);
    canvas.drawLine(tip, p2, paint);
  }

  void _drawDottedArc(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double startAngle,
    required double sweepAngle,
  }) {
    const dots = 16;
    final dotPaint = Paint()..color = PhysioColors.spruce.withValues(alpha: 0.65);
    for (int i = 0; i <= dots; i++) {
      final a = startAngle + sweepAngle * (i / dots);
      final pt = center + Offset(math.cos(a) * radius, math.sin(a) * radius);
      canvas.drawCircle(pt, 1.5, dotPaint);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final dist = (b - a).distance;
    const dash = 5.0;
    const gap = 4.0;
    double d = 0;
    while (d < dist) {
      final t0 = d / dist;
      final t1 = math.min(d + dash, dist) / dist;
      canvas.drawLine(_lerpOffset(a, b, t0), _lerpOffset(a, b, t1), paint);
      d += dash + gap;
    }
  }

  void _drawTargetJointRing(Canvas canvas, Offset center, {required bool active}) {
    if (!active) return;
    canvas.drawCircle(
      center,
      13 + breath * 1.6,
      Paint()
        ..color = PhysioColors.spruce.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      13 + breath * 1.6,
      Paint()
        ..color = PhysioColors.spruce.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;
  Offset _lerpOffset(Offset a, Offset b, double t) =>
      Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

  @override
  bool shouldRepaint(covariant _MiraExercisePainter oldDelegate) {
    return oldDelegate.protocolId != protocolId ||
        oldDelegate.progress != progress ||
        oldDelegate.isHold != isHold ||
        oldDelegate.holdFraction != holdFraction;
  }
}
