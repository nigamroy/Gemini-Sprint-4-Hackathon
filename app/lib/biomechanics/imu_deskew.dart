/// Gyro-calibrated 3D coordinate deskew and deterministic joint kinematics.
///
/// Implements the locked floor-propped smartphone rotation transform:
///   p_world = R_x(-theta) * R_z(-phi) * p_cam
///
/// Pure Dart only (`dart:math`). Zero Flutter UI dependencies.
library;

import 'dart:math' as math;

import 'pose_landmark.dart';

/// Deterministic 3D rotation & joint geometry calculator.
class ImuDeskew {
  ImuDeskew._();

  static const double _degToRad = math.pi / 180.0;
  static const double _radToDeg = 180.0 / math.pi;

  /// Transforms a camera-space 3D landmark `p_cam` into gravity-aligned world
  /// coordinates via `p_world = R_x(-pitch) * R_z(-roll) * p_cam`.
  ///
  /// - [pitchDeg]: backward tilt angle `theta` of the floor-propped phone (0..25 deg).
  /// - [rollDeg]: lateral roll angle `phi` from horizontal level.
  static Landmark3D deskewPoint(
    Landmark3D p, {
    required double pitchDeg,
    double rollDeg = 0.0,
  }) {
    final negPhi = -rollDeg * _degToRad;
    final cosPhi = math.cos(negPhi);
    final sinPhi = math.sin(negPhi);

    // Step 1: p1 = R_z(-phi) * p_cam
    final x1 = cosPhi * p.x - sinPhi * p.y;
    final y1 = sinPhi * p.x + cosPhi * p.y;
    final z1 = p.z;

    final negTheta = -pitchDeg * _degToRad;
    final cosTheta = math.cos(negTheta);
    final sinTheta = math.sin(negTheta);

    // Step 2: p_world = R_x(-theta) * p1
    final xw = x1;
    final yw = cosTheta * y1 - sinTheta * z1;
    final zw = sinTheta * y1 + cosTheta * z1;

    return p.copyWith(x: xw, y: yw, z: zw);
  }

  /// Deskews an entire landmark map into gravity-aligned 3D world space.
  static Map<int, Landmark3D> deskewLandmarks(
    Map<int, Landmark3D> landmarks, {
    required double pitchDeg,
    double rollDeg = 0.0,
  }) {
    return landmarks.map(
      (index, lm) => MapEntry(
        index,
        deskewPoint(lm, pitchDeg: pitchDeg, rollDeg: rollDeg),
      ),
    );
  }

  /// Exact inverse projection `p_cam = R_z(+phi) * R_x(+theta) * p_world`.
  ///
  /// Used for unit-test ground-truth verification and interactive floor-tilt
  /// camera simulation.
  static Landmark3D tiltPointForSimulation(
    Landmark3D pWorld, {
    required double pitchDeg,
    double rollDeg = 0.0,
  }) {
    final theta = pitchDeg * _degToRad;
    final cosTheta = math.cos(theta);
    final sinTheta = math.sin(theta);

    // Step 1: p1 = R_x(+theta) * p_world
    final x1 = pWorld.x;
    final y1 = cosTheta * pWorld.y - sinTheta * pWorld.z;
    final z1 = sinTheta * pWorld.y + cosTheta * pWorld.z;

    final phi = rollDeg * _degToRad;
    final cosPhi = math.cos(phi);
    final sinPhi = math.sin(phi);

    // Step 2: p_cam = R_z(+phi) * p1
    final xc = cosPhi * x1 - sinPhi * y1;
    final yc = sinPhi * x1 + cosPhi * y1;
    final zc = z1;

    return pWorld.copyWith(x: xc, y: yc, z: zc);
  }

  /// Computes the 3D interior joint angle at vertex [b] formed by [a] - [b] - [c],
  /// returned in `[0.0, 180.0]` degrees using the numerically stable cross-product
  /// `atan2(||u x v||, u · v)` formulation (avoids `acos` precision collapse near
  /// `0°` and `180°` full knee/hip extension).
  static double angleDegrees(Landmark3D a, Landmark3D b, Landmark3D c) {
    final bax = a.x - b.x;
    final bay = a.y - b.y;
    final baz = a.z - b.z;

    final bcx = c.x - b.x;
    final bcy = c.y - b.y;
    final bcz = c.z - b.z;

    final magBASq = bax * bax + bay * bay + baz * baz;
    final magBCSq = bcx * bcx + bcy * bcy + bcz * bcz;
    if (magBASq < 1e-12 || magBCSq < 1e-12) {
      return 0.0;
    }

    final cx = bay * bcz - baz * bcy;
    final cy = baz * bcx - bax * bcz;
    final cz = bax * bcy - bay * bcx;
    final crossMag = math.sqrt(cx * cx + cy * cy + cz * cz);
    final dot = bax * bcx + bay * bcy + baz * bcz;
    return math.atan2(crossMag, dot) * _radToDeg;
  }

  /// Computes naive 2D image-plane angle at vertex [b] using only `(x, y)`
  /// without depth or IMU pitch/roll deskew, for comparing raw tilted 2D
  /// phone tracking against PhysioMirror's gravity-deskewed 3D pipeline.
  static double naive2dAngleDegrees(Landmark3D a, Landmark3D b, Landmark3D c) {
    final bax = a.x - b.x;
    final bay = a.y - b.y;

    final bcx = c.x - b.x;
    final bcy = c.y - b.y;

    final magBASq = bax * bax + bay * bay;
    final magBCSq = bcx * bcx + bcy * bcy;
    if (magBASq < 1e-12 || magBCSq < 1e-12) {
      return 0.0;
    }

    final crossMag = (bax * bcy - bay * bcx).abs();
    final dot = bax * bcx + bay * bcy;
    return math.atan2(crossMag, dot) * _radToDeg;
  }

  /// Acute 3D angle in degrees between segment `[from -> to]` and the gravity
  /// vertical Y-axis (`0°` = perfectly vertical, `90°` = horizontal).
  static double angleFromVerticalDeg(Landmark3D from, Landmark3D to) {
    final dx = to.x - from.x;
    final dy = (to.y - from.y).abs();
    final dz = to.z - from.z;
    final horiz = math.sqrt(dx * dx + dz * dz);
    if (horiz < 1e-9 && dy < 1e-9) return 0.0;
    return math.atan2(horiz, dy) * _radToDeg;
  }

  /// Acute 2D camera-plane angle from vertical using only `(x, y)`.
  static double naive2dAngleFromVerticalDeg(Landmark3D from, Landmark3D to) {
    final dx = (to.x - from.x).abs();
    final dy = (to.y - from.y).abs();
    if (dx < 1e-9 && dy < 1e-9) return 0.0;
    return math.atan2(dx, dy) * _radToDeg;
  }

  /// Tilt angle in degrees of a bilateral joint line (e.g., shoulders or hips)
  /// relative to the gravity horizontal XZ plane (`0°` = perfectly level).
  ///
  /// Invariant to 30° diagonal camera stance.
  static double horizontalTiltDeg(Landmark3D left, Landmark3D right) {
    final dx = right.x - left.x;
    final dy = (right.y - left.y).abs();
    final dz = right.z - left.z;
    final horiz = math.sqrt(dx * dx + dz * dz);
    if (horiz < 1e-9 && dy < 1e-9) return 0.0;
    return math.atan2(dy, horiz) * _radToDeg;
  }

  /// Computes medial knee valgus angle (degrees inward from the hip-ankle
  /// frontal plane) in gravity-deskewed 3D space.
  ///
  /// Projects onto the pelvic frontal plane defined by `leftHip -> rightHip`
  /// in the gravity XZ plane so a 30° diagonal loose-clothing stance never
  /// creates false valgus readings.
  ///
  /// Returns `0.0°` when knee is aligned or tracking outward (varus/neutral),
  /// and positive degrees (`> 0°`) when the knee collapses medially inward.
  static double kneeValgusDeg({
    required Landmark3D hip,
    required Landmark3D knee,
    required Landmark3D ankle,
    required Landmark3D leftHip,
    required Landmark3D rightHip,
    required bool isLeftLeg,
  }) {
    // Unit vector pointing medially (inward toward midline) in gravity XZ plane.
    var ux = rightHip.x - leftHip.x;
    var uz = rightHip.z - leftHip.z;
    final uLen = math.sqrt(ux * ux + uz * uz);
    if (uLen < 1e-6) {
      ux = 1.0;
      uz = 0.0;
    } else {
      ux /= uLen;
      uz /= uLen;
    }
    if (!isLeftLeg) {
      ux = -ux;
      uz = -uz;
    }

    // Medial projection of femur (hip -> knee) and hip -> ankle vectors.
    final femurMedial = (knee.x - hip.x) * ux + (knee.z - hip.z) * uz;
    final ankleMedial = (ankle.x - hip.x) * ux + (ankle.z - hip.z) * uz;

    final femurVert = (knee.y - hip.y).abs();
    final tibiaVert = (ankle.y - knee.y).abs();
    if (femurVert < 0.04 || tibiaVert < 0.04) {
      return 0.0;
    }

    final alphaFemur = math.atan2(femurMedial, femurVert);
    final alphaTibia = math.atan2(ankleMedial - femurMedial, tibiaVert);

    // Positive when knee collapses medially inward past the hip-ankle line.
    final valgus = (alphaFemur - alphaTibia) * _radToDeg;
    return valgus > 0.0 ? valgus : 0.0;
  }
}
