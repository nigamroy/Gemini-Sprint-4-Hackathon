import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../biomechanics/biomechanics.dart';
import '../../core/models/protocol_models.dart';
import '../../core/theme/physio_theme.dart';

/// Real-time 33-joint MediaPipe skeleton overlay painter.
///
/// - Healthy aligned segments & joints render in Clinical Spruce (#11644D)
///   with a subtle sage/mint halo for visibility over live bedroom video.
/// - Occluded joints (`visibility < 0.65`) render honestly as dashed/translucent
///   slate segments & hollow dots.
/// - Faulting joints in `snapshot.highlightedFaultLandmarks` render unmistakable
///   concentric Terracotta (#C84B24) warning rings.
/// - Displays a live joint angle arc and degree readout badge beside the
///   active primary joint.
class SkeletonPainter extends CustomPainter {
  const SkeletonPainter({
    required this.frame,
    required this.snapshot,
    this.mirrorX = true,
    this.protocol,
  });

  final PoseFrame? frame;
  final BiomechanicsSnapshot snapshot;
  final bool mirrorX;
  final ExerciseProtocol? protocol;

  static const double _occlusionThreshold =
      BiomechanicsEngine.occlusionVisibilityThreshold;

  Offset _toCanvas(Landmark3D lm, Size size) {
    final nx = (mirrorX ? (1.0 - lm.normX) : lm.normX).clamp(0.02, 0.98);
    final ny = lm.normY.clamp(0.02, 0.98);
    return Offset(nx * size.width, ny * size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pose = frame;
    if (pose == null || pose.landmarks.isEmpty) return;

    final landmarks = pose.landmarks;
    final faults = snapshot.highlightedFaultLandmarks;

    // 1. Subtle floor alignment guide line (feet baseline) for 6-ft framing context.
    final leftAnkle = landmarks[LandmarkIndex.leftAnkle];
    final rightAnkle = landmarks[LandmarkIndex.rightAnkle];
    if (leftAnkle != null && rightAnkle != null) {
      final floorY = math.max(
            _toCanvas(leftAnkle, size).dy,
            _toCanvas(rightAnkle, size).dy,
          ) +
          10;
      if (floorY < size.height - 6) {
        final floorPaint = Paint()
          ..color = PhysioColors.hudMint.withValues(alpha: 0.22)
          ..strokeWidth = 1.5;
        _drawDashedLine(
          canvas,
          Offset(size.width * 0.14, floorY),
          Offset(size.width * 0.86, floorY),
          floorPaint,
          dashLen: 8,
          gapLen: 6,
        );
      }
    }

    // 2. Draw primary joint angle arc behind bones for clarity.
    _drawPrimaryJointAngleArc(canvas, size, landmarks);

    // 3. Draw anatomical MediaPipe bone connections.
    for (final (idxA, idxB) in LandmarkIndex.skeletonConnections) {
      final a = landmarks[idxA];
      final b = landmarks[idxB];
      if (a == null || b == null) continue;

      final pA = _toCanvas(a, size);
      final pB = _toCanvas(b, size);
      final occluded =
          a.visibility < _occlusionThreshold || b.visibility < _occlusionThreshold;
      final isFaultSegment =
          !occluded && (faults.contains(idxA) || faults.contains(idxB));

      if (occluded) {
        final dashPaint = Paint()
          ..color = PhysioColors.muted.withValues(alpha: 0.52)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        _drawDashedLine(canvas, pA, pB, dashPaint, dashLen: 7, gapLen: 6);
        continue;
      }

      if (isFaultSegment) {
        final haloPaint = Paint()
          ..color = PhysioColors.terracotta.withValues(alpha: 0.30)
          ..strokeWidth = 11.5
          ..strokeCap = StrokeCap.round;
        final bonePaint = Paint()
          ..color = PhysioColors.terracotta
          ..strokeWidth = 4.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(pA, pB, haloPaint);
        canvas.drawLine(pA, pB, bonePaint);
      } else {
        final haloPaint = Paint()
          ..color = PhysioColors.hudMint.withValues(alpha: 0.34)
          ..strokeWidth = 9.0
          ..strokeCap = StrokeCap.round;
        final bonePaint = Paint()
          ..color = PhysioColors.spruce
          ..strokeWidth = 4.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(pA, pB, haloPaint);
        canvas.drawLine(pA, pB, bonePaint);
      }
    }

    // Subtle neck connection from shoulder midpoint to nose if available.
    final nose = landmarks[LandmarkIndex.nose];
    final lSh = landmarks[LandmarkIndex.leftShoulder];
    final rSh = landmarks[LandmarkIndex.rightShoulder];
    if (nose != null && lSh != null && rSh != null) {
      final neckMid = Offset(
        (_toCanvas(lSh, size).dx + _toCanvas(rSh, size).dx) * 0.5,
        (_toCanvas(lSh, size).dy + _toCanvas(rSh, size).dy) * 0.5,
      );
      final headPt = _toCanvas(nose, size);
      final neckPaint = Paint()
        ..color = (nose.visibility < _occlusionThreshold)
            ? PhysioColors.muted.withValues(alpha: 0.45)
            : PhysioColors.spruce.withValues(alpha: 0.72)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(neckMid, headPt, neckPaint);
    }

    // 4. Draw anatomical joint markers & concentric fault rings.
    const drawnIndices = <int>{
      LandmarkIndex.nose,
      LandmarkIndex.leftShoulder,
      LandmarkIndex.rightShoulder,
      LandmarkIndex.leftElbow,
      LandmarkIndex.rightElbow,
      LandmarkIndex.leftWrist,
      LandmarkIndex.rightWrist,
      LandmarkIndex.leftHip,
      LandmarkIndex.rightHip,
      LandmarkIndex.leftKnee,
      LandmarkIndex.rightKnee,
      LandmarkIndex.leftAnkle,
      LandmarkIndex.rightAnkle,
      LandmarkIndex.leftFootIndex,
      LandmarkIndex.rightFootIndex,
    };

    for (final idx in drawnIndices) {
      final lm = landmarks[idx];
      if (lm == null) continue;
      final pt = _toCanvas(lm, size);
      final occluded = lm.visibility < _occlusionThreshold;
      final isFault = !occluded && faults.contains(idx);

      if (occluded) {
        final fill = Paint()
          ..color = PhysioColors.muted.withValues(alpha: 0.25)
          ..style = PaintingStyle.fill;
        final stroke = Paint()
          ..color = PhysioColors.muted.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(pt, 6.5, fill);
        canvas.drawCircle(pt, 6.5, stroke);
        continue;
      }

      if (isFault) {
        // Concentric Terracotta warning rings highlighting exact compensating joint
        canvas.drawCircle(
          pt,
          23,
          Paint()..color = PhysioColors.terracotta.withValues(alpha: 0.18),
        );
        canvas.drawCircle(
          pt,
          15.5,
          Paint()
            ..color = PhysioColors.terracotta.withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.drawCircle(
          pt,
          9.0,
          Paint()..color = PhysioColors.terracotta,
        );
        canvas.drawCircle(
          pt,
          4.0,
          Paint()..color = PhysioColors.white,
        );
      } else {
        final isHead = idx == LandmarkIndex.nose;
        final outerR = isHead ? 13.0 : 9.5;
        final midR = isHead ? 9.5 : 6.2;
        final innerR = isHead ? 5.5 : 3.8;

        canvas.drawCircle(
          pt,
          outerR,
          Paint()..color = PhysioColors.hudMint.withValues(alpha: 0.30),
        );
        canvas.drawCircle(
          pt,
          midR,
          Paint()..color = PhysioColors.white,
        );
        canvas.drawCircle(
          pt,
          innerR,
          Paint()..color = PhysioColors.spruce,
        );
      }
    }
  }

  void _drawPrimaryJointAngleArc(
    Canvas canvas,
    Size size,
    Map<int, Landmark3D> landmarks,
  ) {
    final (idxA, idxVertex, idxC) = switch (protocol?.protocolId) {
      'shoulder_abduction' => (
          LandmarkIndex.leftHip,
          LandmarkIndex.leftShoulder,
          LandmarkIndex.leftElbow,
        ),
      'glute_bridge' => (
          LandmarkIndex.leftShoulder,
          LandmarkIndex.leftHip,
          LandmarkIndex.leftKnee,
        ),
      'standing_hip_abduction' => (
          LandmarkIndex.leftShoulder,
          LandmarkIndex.leftHip,
          LandmarkIndex.leftAnkle,
        ),
      'single_leg_stance' => (
          LandmarkIndex.leftShoulder,
          LandmarkIndex.leftHip,
          LandmarkIndex.leftKnee,
        ),
      _ => (
          LandmarkIndex.leftHip,
          LandmarkIndex.leftKnee,
          LandmarkIndex.leftAnkle,
        ),
    };

    final a = landmarks[idxA];
    final v = landmarks[idxVertex];
    final c = landmarks[idxC];
    if (a == null || v == null || c == null) return;
    if (v.visibility < _occlusionThreshold) return;

    final pA = _toCanvas(a, size);
    final pV = _toCanvas(v, size);
    final pC = _toCanvas(c, size);

    final ang1 = math.atan2(pA.dy - pV.dy, pA.dx - pV.dx);
    final ang2 = math.atan2(pC.dy - pV.dy, pC.dx - pV.dx);
    var sweep = ang2 - ang1;
    while (sweep > math.pi) {
      sweep -= 2 * math.pi;
    }
    while (sweep < -math.pi) {
      sweep += 2 * math.pi;
    }

    final isFault = snapshot.activeFault != null;
    final arcColor = isFault ? PhysioColors.terracotta : PhysioColors.hudMint;
    const radius = 30.0;
    final rect = Rect.fromCircle(center: pV, radius: radius);

    canvas.drawArc(
      rect,
      ang1,
      sweep,
      true,
      Paint()..color = arcColor.withValues(alpha: 0.22),
    );
    canvas.drawArc(
      rect,
      ang1,
      sweep,
      false,
      Paint()
        ..color = isFault ? PhysioColors.terracotta : PhysioColors.spruce
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Degree readout badge beside the active joint
    final angleLabel = '${snapshot.primaryAngleDeg.toStringAsFixed(0)}°';
    final textPainter = TextPainter(
      text: TextSpan(
        text: angleLabel,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: isFault ? Colors.white : PhysioColors.hudMint,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillWidth = textPainter.width + 16;
    final pillHeight = textPainter.height + 8;
    final dx = (pV.dx + 20)
        .clamp(8.0, math.max(8.0, size.width - pillWidth - 8))
        .toDouble();
    final dy = (pV.dy - pillHeight - 10)
        .clamp(8.0, math.max(8.0, size.height - pillHeight - 8))
        .toDouble();

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(dx, dy, pillWidth, pillHeight),
      const Radius.circular(8),
    );

    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = isFault
            ? PhysioColors.terracotta
            : PhysioColors.hudObsidian.withValues(alpha: 0.88),
    );
    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = isFault
            ? PhysioColors.white.withValues(alpha: 0.65)
            : PhysioColors.hudMint.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    textPainter.paint(canvas, Offset(dx + 8, dy + 4));
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dashLen = 7,
    double gapLen = 5,
  }) {
    final total = (end - start).distance;
    if (total < 1e-3) return;
    final dir = (end - start) / total;
    var dist = 0.0;
    while (dist < total) {
      final segEnd = math.min(dist + dashLen, total);
      canvas.drawLine(start + dir * dist, start + dir * segEnd, paint);
      dist += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) {
    return oldDelegate.frame != frame ||
        oldDelegate.snapshot != snapshot ||
        oldDelegate.mirrorX != mirrorX ||
        oldDelegate.protocol?.protocolId != protocol?.protocolId;
  }
}
