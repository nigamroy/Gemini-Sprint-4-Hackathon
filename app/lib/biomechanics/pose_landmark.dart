/// Pure Dart 3D pose landmark and frame models for PhysioMirror biomechanics.
///
/// Zero Flutter UI imports — runs cleanly in headless unit tests at 1000+ FPS.
library;

/// Canonical MediaPipe Pose Landmarker (33-joint) indices locked in SPEC_LOCK.md.
abstract final class LandmarkIndex {
  static const int nose = 0;
  static const int leftShoulder = 11;
  static const int rightShoulder = 12;
  static const int leftElbow = 13;
  static const int rightElbow = 14;
  static const int leftWrist = 15;
  static const int rightWrist = 16;
  static const int leftHip = 23;
  static const int rightHip = 24;
  static const int leftKnee = 25;
  static const int rightKnee = 26;
  static const int leftAnkle = 27;
  static const int rightAnkle = 28;
  static const int leftHeel = 29;
  static const int rightHeel = 30;
  static const int leftFootIndex = 31;
  static const int rightFootIndex = 32;

  /// Canonical anatomical bone segments for live skeleton overlay rendering.
  static const List<(int, int)> skeletonConnections = [
    // Torso
    (leftShoulder, rightShoulder),
    (leftShoulder, leftHip),
    (rightShoulder, rightHip),
    (leftHip, rightHip),
    // Left arm
    (leftShoulder, leftElbow),
    (leftElbow, leftWrist),
    // Right arm
    (rightShoulder, rightElbow),
    (rightElbow, rightWrist),
    // Left leg
    (leftHip, leftKnee),
    (leftKnee, leftAnkle),
    (leftAnkle, leftFootIndex),
    // Right leg
    (rightHip, rightKnee),
    (rightKnee, rightAnkle),
    (rightAnkle, rightFootIndex),
  ];
}

/// Single 3D world pose joint in meters plus normalized [0..1] screen coords.
///
/// MediaPipe 3D world coordinate convention:
/// - Origin at hip midpoint.
/// - +X: horizontal right in camera view.
/// - +Y: downward along gravity (when phone is upright).
/// - +Z: depth away from camera (negative Z = closer to camera).
class Landmark3D {
  const Landmark3D({
    required this.x,
    required this.y,
    required this.z,
    this.visibility = 1.0,
    this.normX = 0.5,
    this.normY = 0.5,
  });

  /// 3D world X coordinate in meters.
  final double x;

  /// 3D world Y coordinate in meters.
  final double y;

  /// 3D world Z coordinate in meters.
  final double z;

  /// Pose visibility confidence in [0.0, 1.0].
  /// Loose-clothing occlusion guard triggers when visibility < 0.65.
  final double visibility;

  /// Normalized horizontal screen coordinate in [0.0, 1.0] for overlay drawing.
  final double normX;

  /// Normalized vertical screen coordinate in [0.0, 1.0] for overlay drawing.
  final double normY;

  Landmark3D copyWith({
    double? x,
    double? y,
    double? z,
    double? visibility,
    double? normX,
    double? normY,
  }) {
    return Landmark3D(
      x: x ?? this.x,
      y: y ?? this.y,
      z: z ?? this.z,
      visibility: visibility ?? this.visibility,
      normX: normX ?? this.normX,
      normY: normY ?? this.normY,
    );
  }

  /// Midpoint between two 3D landmarks (using minimum visibility of the pair).
  static Landmark3D midpoint(Landmark3D a, Landmark3D b) {
    return Landmark3D(
      x: (a.x + b.x) * 0.5,
      y: (a.y + b.y) * 0.5,
      z: (a.z + b.z) * 0.5,
      visibility: a.visibility < b.visibility ? a.visibility : b.visibility,
      normX: (a.normX + b.normX) * 0.5,
      normY: (a.normY + b.normY) * 0.5,
    );
  }

  @override
  String toString() =>
      'Landmark3D(x: ${x.toStringAsFixed(3)}, y: ${y.toStringAsFixed(3)}, '
      'z: ${z.toStringAsFixed(3)}, vis: ${visibility.toStringAsFixed(2)})';
}

/// Immutable pose landmark packet extracted strictly in volatile RAM.
///
/// Zero camera pixels or image buffers are stored here.
class PoseFrame {
  const PoseFrame({
    required this.timestamp,
    required this.landmarks,
    this.isLiveCamera = false,
  });

  final DateTime timestamp;
  final Map<int, Landmark3D> landmarks;
  final bool isLiveCamera;

  double get timestampSec => timestamp.microsecondsSinceEpoch / 1000000.0;

  Landmark3D? operator [](int index) => landmarks[index];
}
