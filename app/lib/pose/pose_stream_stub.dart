/// Non-web / VM test implementation of [PoseStreamService].
///
/// Runs the 30 FPS pure-Dart [InteractiveKinematicPoseGenerator] seamlessly on
/// unit tests, desktop, and non-web platforms. Gracefully reports camera
/// unavailability if `startLiveCamera()` is invoked outside a Web browser.
library;

import 'dart:async';

import '../biomechanics/pose_landmark.dart';
import '../core/models/protocol_models.dart';
import 'pose_stream_service.dart';

PoseStreamService createPlatformPoseStreamService() => _StubPoseStreamService();

class _StubPoseStreamService implements PoseStreamService {
  final StreamController<PoseFrame> _controller =
      StreamController<PoseFrame>.broadcast();
  final InteractiveKinematicPoseGenerator _demoGenerator =
      InteractiveKinematicPoseGenerator();

  Timer? _demoTimer;
  PoseStreamMode _mode = PoseStreamMode.interactiveDemo;
  bool _isCameraRunning = false;
  String? _cameraError;
  bool _disposed = false;

  @override
  Stream<PoseFrame> get frames => _controller.stream;

  @override
  PoseStreamMode get mode => _mode;

  @override
  bool get isCameraRunning => _isCameraRunning;

  @override
  String? get cameraError => _cameraError;

  @override
  String get webVideoViewType => PoseStreamService.defaultWebVideoViewType;

  @override
  Future<bool> startLiveCamera() async {
    _isCameraRunning = false;
    _mode = PoseStreamMode.interactiveDemo;
    _cameraError =
        'Live MediaPipe webcam bridge is active on Chrome Web. Running Interactive 3D Demo Mode here.';
    return false;
  }

  @override
  Future<void> stop() async {
    _demoTimer?.cancel();
    _demoTimer = null;
    _isCameraRunning = false;
  }

  @override
  void startInteractiveDemo(ExerciseProtocol protocol) {
    if (_disposed) return;
    _demoTimer?.cancel();
    _isCameraRunning = false;
    _mode = PoseStreamMode.interactiveDemo;
    _demoGenerator.configureProtocol(protocol);

    // Emit an immediate first frame so UI frames right away without 33ms delay.
    if (!_controller.isClosed) {
      _controller.add(_demoGenerator.nextFrame(DateTime.now()));
    }

    _demoTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (_disposed || _controller.isClosed) return;
      _controller.add(_demoGenerator.nextFrame(DateTime.now()));
    });
  }

  @override
  void injectDemoScenario(DemoFaultInjection injection) {
    _demoGenerator.injectScenario(injection);
  }

  @override
  void dispose() {
    _disposed = true;
    _demoTimer?.cancel();
    _demoTimer = null;
    _isCameraRunning = false;
    if (!_controller.isClosed) {
      _controller.close();
    }
  }
}
