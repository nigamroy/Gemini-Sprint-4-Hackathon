/// Flutter Web implementation of [PoseStreamService] bridging
/// `window.PhysioMirrorPose` (`web/mediapipe_bridge.js`) via modern
/// `dart:js_interop` and `package:web`.
///
/// Strictly 100% RAM-only pose landmarks — zero video recording, zero frame
/// persistence, zero frame network transmission.
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import '../biomechanics/pose_landmark.dart';
import '../core/models/protocol_models.dart';
import 'pose_stream_service.dart';

@JS('PhysioMirrorPose')
external _PhysioMirrorPoseJs? get _physioMirrorPoseJs;

extension type _PhysioMirrorPoseJs._(JSObject _) implements JSObject {
  external bool isSupported();
  external JSPromise<JSBoolean> startCamera(
    String containerId,
    JSFunction onLandmarks,
    JSFunction onError,
  );
  external void stopCamera();
}

extension type _JsLandmark._(JSObject _) implements JSObject {
  external double get x;
  external double get y;
  external double get z;
  external double? get visibility;
}

extension type _JsPosePayload._(JSObject _) implements JSObject {
  external JSArray<_JsLandmark>? get landmarks;
  external JSArray<_JsLandmark>? get worldLandmarks;
  external double get ts;
}

PoseStreamService createPlatformPoseStreamService() => _WebPoseStreamService();

class _WebPoseStreamService implements PoseStreamService {
  _WebPoseStreamService() {
    _registerVideoPlatformViewOnce();
  }

  static bool _viewFactoryRegistered = false;
  static const String _domContainerId = 'physiomirror-webcam-container';

  final StreamController<PoseFrame> _controller =
      StreamController<PoseFrame>.broadcast();
  final InteractiveKinematicPoseGenerator _demoGenerator =
      InteractiveKinematicPoseGenerator();

  Timer? _demoTimer;
  PoseStreamMode _mode = PoseStreamMode.interactiveDemo;
  bool _isCameraRunning = false;
  String? _cameraError;
  bool _disposed = false;

  static void _registerVideoPlatformViewOnce() {
    if (_viewFactoryRegistered) return;
    _viewFactoryRegistered = true;

    ui_web.platformViewRegistry.registerViewFactory(
      PoseStreamService.defaultWebVideoViewType,
      (int viewId) {
        // Clear stale id if an older platform view div still exists in DOM.
        final existing = web.document.getElementById(_domContainerId);
        if (existing != null) {
          existing.id = '${_domContainerId}_stale_$viewId';
        }

        final container = web.HTMLDivElement()
          ..id = _domContainerId
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.position = 'relative'
          ..style.overflow = 'hidden'
          ..style.backgroundColor = '#181817';
        return container;
      },
    );
  }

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
    if (_disposed) return false;
    _demoTimer?.cancel();
    _demoTimer = null;
    _cameraError = null;

    final bridge = _physioMirrorPoseJs;
    if (bridge == null || !bridge.isSupported()) {
      _isCameraRunning = false;
      _mode = PoseStreamMode.interactiveDemo;
      _cameraError =
          'Camera tracking is unavailable in this browser context. Switched to Interactive 3D Demo Mode.';
      return false;
    }

    try {
      final onLandmarks = _handleJsLandmarks.toJS;
      final onError = _handleJsError.toJS;

      final startedJs = await bridge
          .startCamera(_domContainerId, onLandmarks, onError)
          .toDart;
      final started = startedJs.toDart;

      if (started && !_disposed) {
        _isCameraRunning = true;
        _mode = PoseStreamMode.liveWebcam;
        _cameraError = null;
        return true;
      }

      _isCameraRunning = false;
      _mode = PoseStreamMode.interactiveDemo;
      _cameraError ??=
          'Could not start webcam. You can continue seamlessly in Interactive 3D Demo Mode.';
      return false;
    } catch (e) {
      _isCameraRunning = false;
      _mode = PoseStreamMode.interactiveDemo;
      _cameraError =
          'Webcam permission or WebGL unavailable ($e). Running Interactive 3D Demo Mode.';
      return false;
    }
  }

  void _handleJsLandmarks(_JsPosePayload payload) {
    if (_disposed || _controller.isClosed) return;

    final normArray = payload.landmarks?.toDart;
    final worldArray = payload.worldLandmarks?.toDart;

    if (normArray == null ||
        worldArray == null ||
        normArray.isEmpty ||
        worldArray.isEmpty) {
      _controller.add(
        PoseFrame(
          timestamp: DateTime.now(),
          landmarks: const {},
          isLiveCamera: true,
        ),
      );
      return;
    }

    final count = normArray.length < worldArray.length
        ? normArray.length
        : worldArray.length;
    final map = <int, Landmark3D>{};

    for (var i = 0; i < count; i++) {
      final norm = normArray[i];
      final world = worldArray[i];
      final vis = world.visibility ?? norm.visibility ?? 0.9;
      // Mirror normX (1.0 - norm.x) so skeleton aligns cleanly over the
      // horizontally mirrored bedroom-mirror <video> feed.
      map[i] = Landmark3D(
        x: world.x,
        y: world.y,
        z: world.z,
        visibility: vis.clamp(0.0, 1.0),
        normX: (1.0 - norm.x).clamp(0.0, 1.0),
        normY: norm.y.clamp(0.0, 1.0),
      );
    }

    _controller.add(
      PoseFrame(
        timestamp: DateTime.now(),
        landmarks: map,
        isLiveCamera: true,
      ),
    );
  }

  void _handleJsError(JSString message) {
    _cameraError = message.toDart;
    _isCameraRunning = false;
  }

  @override
  Future<void> stop() async {
    _demoTimer?.cancel();
    _demoTimer = null;
    if (_isCameraRunning) {
      try {
        _physioMirrorPoseJs?.stopCamera();
      } catch (_) {}
    }
    _isCameraRunning = false;
  }

  @override
  void startInteractiveDemo(ExerciseProtocol protocol) {
    if (_disposed) return;
    _demoTimer?.cancel();
    if (_isCameraRunning) {
      try {
        _physioMirrorPoseJs?.stopCamera();
      } catch (_) {}
      _isCameraRunning = false;
    }

    _mode = PoseStreamMode.interactiveDemo;
    _demoGenerator.configureProtocol(protocol);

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
    try {
      _physioMirrorPoseJs?.stopCamera();
    } catch (_) {}
    _isCameraRunning = false;
    if (!_controller.isClosed) {
      _controller.close();
    }
  }
}
