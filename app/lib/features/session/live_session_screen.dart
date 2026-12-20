import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../audio/voice_coach_service.dart';
import '../../audio/voice_cue_cadence.dart';
import '../../biomechanics/biomechanics.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/i18n/clinical_cues.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';
import '../../core/widgets/animated_mira_coach.dart';
import '../../core/widgets/language_pill_bar.dart';
import '../../pose/pose_stream_service.dart';
import '../assistant/assistant_chat_screen.dart';
import 'guided_demo_stage.dart';
import 'skeleton_painter.dart';

/// Live Patient Floor HUD combining:
/// - RAM-only MediaPipe 3D webcam tracking (or seamless Guided 3D Demo fallback)
/// - Real-time color-coded 33-joint SkeletonPainter overlay
/// - Picture-in-Picture Coach Mira Cartoon Exercise Guide
/// - High-contrast 6-ft obsidian rep counter, IMU Tilt Lock, Form Guard,
///   5-language voice audio out strip, Quick Test Controls, and 64 dp Emergency STOP.
///
/// Strictly zero network requests while a workout session is active (Rule 02).
class LiveSessionScreen extends ConsumerStatefulWidget {
  const LiveSessionScreen({
    super.key,
    required this.protocolId,
    required this.onCompleteSession,
    required this.onExit,
  });

  final String protocolId;
  final void Function(SessionTelemetrySummary summary) onCompleteSession;
  final VoidCallback onExit;

  @override
  ConsumerState<LiveSessionScreen> createState() => _LiveSessionScreenState();
}

class _LiveSessionScreenState extends ConsumerState<LiveSessionScreen> {
  late ExerciseProtocol _protocol;
  late BiomechanicsEngine _engine;
  late final PoseStreamService _poseService;
  late final VoiceCoachService _voiceCoach;

  StreamSubscription<PoseFrame>? _poseSub;
  PoseFrame? _latestFrame;
  late BiomechanicsSnapshot _snapshot;

  PoseStreamMode _activeMode = PoseStreamMode.interactiveDemo;
  bool _startingCamera = false;
  String? _cameraNotice;
  bool _showCoachPip = true;
  bool _showQuickControls = true;

  late final DateTime _sessionStartedAt;
  final VoiceCueCadenceController _cadence = VoiceCueCadenceController();
  int _lastCleanReps = 0;
  String _currentCueKey = 'CALIBRATED_READY';

  @override
  void initState() {
    super.initState();
    _sessionStartedAt = DateTime.now();
    _protocol = ExerciseProtocol.byId(widget.protocolId);
    final initialPrescription = ref
        .read(patientProgressProvider)
        .prescriptionFor(_protocol.protocolId);

    _engine = BiomechanicsEngine(
      protocol: _protocol,
      prescription: initialPrescription,
    );
    _snapshot = _engine.currentSnapshot;
    _poseService = PoseStreamService();
    _voiceCoach = VoiceCoachService();

    _poseSub = _poseService.frames.listen(_onPoseFrame);

    // Start smoothly: on Web attempt live RAM-only webcam with instant fallback
    // to Guided 3D Demo if camera is denied/absent; on non-web/tests start demo immediately.
    if (kIsWeb) {
      _activeMode = PoseStreamMode.liveWebcam;
      _startingCamera = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _activateLiveWebcam(fallbackToDemoOnFailure: true);
      });
    } else {
      _activateGuidedDemo();
    }
  }

  @override
  void dispose() {
    _poseSub?.cancel();
    _poseService.dispose();
    _voiceCoach.dispose();
    super.dispose();
  }

  Future<void> _activateLiveWebcam({
    required bool fallbackToDemoOnFailure,
  }) async {
    if (!mounted) return;
    setState(() {
      _activeMode = PoseStreamMode.liveWebcam;
      _startingCamera = true;
      _cameraNotice = null;
    });

    // Wait one frame so HtmlElementView mounts its DOM container before bridge starts.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;

    final started = await _poseService.startLiveCamera();
    if (!mounted) return;

    if (started) {
      setState(() {
        _startingCamera = false;
        _activeMode = PoseStreamMode.liveWebcam;
        _cameraNotice = null;
      });
      return;
    }

    final notice = _poseService.cameraError ??
        'Webcam unavailable or permission declined — running Guided 3D Demo Tracking.';
    if (fallbackToDemoOnFailure) {
      _activateGuidedDemo(notice: notice);
    } else {
      setState(() {
        _startingCamera = false;
        _cameraNotice = notice;
      });
    }
  }

  void _activateGuidedDemo({String? notice}) {
    _poseService.startInteractiveDemo(_protocol);
    if (!mounted) return;
    setState(() {
      _startingCamera = false;
      _activeMode = PoseStreamMode.interactiveDemo;
      _cameraNotice = notice;
    });
  }

  void _onPoseFrame(PoseFrame frame) {
    if (!mounted) return;
    final pitchDeg = ref.read(calibratedImuPitchProvider);
    final rollDeg = ref.read(calibratedImuRollProvider);
    final language = ref.read(languageProvider);

    final next = _engine.processFrame(
      frame,
      imuPitchDeg: pitchDeg,
      imuRollDeg: rollDeg,
    );

    _dispatchAudioAndCues(next, language);

    setState(() {
      _latestFrame = frame;
      _snapshot = next;
    });
  }

  void _dispatchAudioAndCues(
    BiomechanicsSnapshot next,
    SupportedLanguage language,
  ) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // 1. Clean rep harmonic completion bell + warm milestone encouragement
    if (next.cleanReps > _lastCleanReps) {
      _lastCleanReps = next.cleanReps;
      _voiceCoach.playCleanRepChime();

      final praise = AppStrings.of(language)
          .milestonePraise(next.cleanReps, next.targetReps);
      if (praise.isNotEmpty && !_voiceCoach.isSpeaking) {
        _cadence.noteEncouragementSpoken(nowMs);
        _voiceCoach.speakPlainText(praise, language);
        return;
      }
    }

    // 2. Rising-pitch depth tone (440 -> 660 Hz) during active descent/hold
    if (!next.isOccluded &&
        next.phase != FsmPhase.aborted &&
        (next.phase == FsmPhase.eccentric || next.phase == FsmPhase.isoHold)) {
      _voiceCoach.playDepthProgress(next.depthProgress);
    }

    final cueKey = next.activeCueKey;
    if (cueKey != null && cueKey.isNotEmpty) {
      _currentCueKey = cueKey;
    }

    // 3. Calm, non-nagging voice cadence policy:
    //    - Occlusion speaks at most ONCE per continuous episode (never repeats every 6s)
    //    - Repeated form faults back off cleanly (9s, max 2 reminders until cleared)
    //    - Never clips an ongoing normal coaching sentence mid-word
    //    - Priority 1 Safe ROM Limit & Emergency Abort still interrupt immediately
    final decision = _cadence.evaluate(
      snapshot: next,
      nowMs: nowMs,
      isCurrentlySpeaking: _voiceCoach.isSpeaking,
    );

    if (!decision.shouldSpeak || decision.cueKey == null) return;

    if (decision.playCalibrationChime) {
      _voiceCoach.playCalibrationChime();
    } else if (decision.playFaultChime) {
      _voiceCoach.playFaultChime();
    }

    _voiceCoach.speakCueKey(
      decision.cueKey!,
      language,
      urgent: decision.urgent,
    );
  }

  void _handleEmergencyAbort({String reason = 'manual_stop_button'}) {
    final language = ref.read(languageProvider);
    final abortedSnapshot = _engine.triggerEmergencyAbort(reason: reason);
    _voiceCoach.playAbortTone();
    _voiceCoach.speakCueKey('VOICE_ABORT_ACK', language, urgent: true);

    setState(() {
      _snapshot = abortedSnapshot;
      _currentCueKey = 'VOICE_ABORT_ACK';
    });
  }

  void _triggerQuickTestScenario(DemoFaultInjection injection) {
    if (_snapshot.phase == FsmPhase.aborted) {
      _resetAndResumeSet();
    }
    if (_activeMode != PoseStreamMode.interactiveDemo) {
      _activateGuidedDemo(
        notice: 'Switched to Guided Demo Tracking for Quick Test Verification.',
      );
    }
    _poseService.injectDemoScenario(injection);
  }

  void _simulateVoiceAbortPhrase() {
    // Runs the exact SPEC_LOCK keyword matcher for "Stop" / "रुको"
    const spokenSample = 'रुको';
    if (ClinicalCues.matchesAbortKeyword(spokenSample)) {
      _handleEmergencyAbort(reason: 'voice_abort_ruko');
    }
  }

  void _resetAndResumeSet() {
    _engine.reset();
    _cadence.reset();
    _lastCleanReps = 0;
    _currentCueKey = 'CALIBRATED_READY';
    setState(() {
      _snapshot = _engine.currentSnapshot;
    });
  }

  void _finishAndOpenDoctorCard() {
    _poseService.stop();
    _voiceCoach.stopSpeaking();

    final progress = ref.read(patientProgressProvider);
    final language = ref.read(languageProvider);
    final pitchDeg = ref.read(calibratedImuPitchProvider);
    final rollDeg = ref.read(calibratedImuRollProvider);
    final elapsedSec =
        DateTime.now().difference(_sessionStartedAt).inSeconds.clamp(1, 7200);

    final summary = _engine.buildSessionSummary(
      patientId: progress.patientId,
      language: language,
      imuPitchDeg: pitchDeg,
      imuRollDeg: rollDeg,
      painVasBefore: progress.painVasCurrent,
      painVasAfter: progress.painVasCurrent,
      durationSec: elapsedSec,
    );

    widget.onCompleteSession(summary);
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final pitchDeg = ref.watch(calibratedImuPitchProvider);
    final progress = ref.watch(patientProgressProvider);
    final prescription = progress.prescriptionFor(_protocol.protocolId);

    // Keep engine prescription live-synced whenever clinician updates Safe ROM Ceiling.
    _engine.updatePrescription(prescription);

    final liveCueText = ClinicalCues.voiceCue(_currentCueKey, language);

    return Scaffold(
      backgroundColor: PhysioColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, language),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 940;
                  if (wide) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [
                                Expanded(
                                  child: _buildCameraTrackingStage(
                                    context,
                                    prescription,
                                    compactPip: false,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildQuickTestControlsBar(context),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 5,
                            child: SingleChildScrollView(
                              child: _buildFloorHudPanel(
                                context,
                                language: language,
                                pitchDeg: pitchDeg,
                                prescription: prescription,
                                liveCueText: liveCueText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Mobile / Narrow Tablet vertical layout:
                  // Edge-to-edge full-screen camera stage with transparent in-window
                  // Rep HUD + Coach Mira PiP, followed by scrollable clinical controls.
                  final mobileStageHeight = _activeMode == PoseStreamMode.liveWebcam
                      ? (constraints.maxHeight - 16).clamp(520.0, 820.0)
                      : (constraints.maxHeight * 0.80).clamp(470.0, 680.0);

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: mobileStageHeight,
                          child: _buildCameraTrackingStage(
                            context,
                            prescription,
                            compactPip: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildFloorHudPanel(
                          context,
                          language: language,
                          pitchDeg: pitchDeg,
                          prescription: prescription,
                          liveCueText: liveCueText,
                        ),
                        const SizedBox(height: 12),
                        _buildQuickTestControlsBar(context),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, SupportedLanguage language) {
    final s = AppStrings.of(language);
    final isNarrow = MediaQuery.sizeOf(context).width < 940;

    if (isNarrow) {
      // Sleek single-row mobile bar (~54 px) so the camera window gets full-screen height
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: const BoxDecoration(
          color: PhysioColors.white,
          border: Border(
            bottom: BorderSide(color: PhysioColors.border, width: 1),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: s.back,
                onPressed: () {
                  _poseService.stop();
                  _voiceCoach.stopSpeaking();
                  widget.onExit();
                },
                icon: const Icon(Icons.arrow_back_rounded, size: 22),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.protocolDisplayName(_protocol),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          height: 1.15,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    s.offlineZeroUploaded,
                    style: PhysioTheme.telemetry(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: PhysioColors.spruce,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const LanguagePillBar(compact: true),
            const SizedBox(width: 6),
            SizedBox(
              width: 40,
              height: 40,
              child: Material(
                color: _voiceCoach.muted
                    ? PhysioColors.clayWash
                    : PhysioColors.stone,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() {
                    _voiceCoach.muted = !_voiceCoach.muted;
                  }),
                  child: Icon(
                    _voiceCoach.muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    size: 20,
                    color: _voiceCoach.muted
                        ? PhysioColors.terracotta
                        : PhysioColors.spruce,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 40,
              height: 40,
              child: Material(
                color: PhysioColors.sageWash,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => showMiraHelpSheet(context),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    size: 20,
                    color: PhysioColors.spruceDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: PhysioColors.white,
        border: Border(
          bottom: BorderSide(color: PhysioColors.border, width: 1),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: s.back,
                  onPressed: () {
                    _poseService.stop();
                    _voiceCoach.stopSpeaking();
                    widget.onExit();
                  },
                  icon: const Icon(Icons.arrow_back_rounded, size: 24),
                ),
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.protocolDisplayName(_protocol),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 16.5,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      s.protocolIndication(_protocol),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: PhysioColors.slate,
                            fontSize: 12.5,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Mandatory Rule 02 Honest Privacy Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: PhysioColors.sageWash,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: PhysioColors.sageBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 15,
                      color: PhysioColors.spruce,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.offlineZeroUploaded,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PhysioTheme.telemetry(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: PhysioColors.spruceDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const LanguagePillBar(compact: true),
              Tooltip(
                message: _voiceCoach.muted ? 'Unmute voice coach' : 'Mute audio',
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Material(
                    color: _voiceCoach.muted
                        ? PhysioColors.clayWash
                        : PhysioColors.stone,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() {
                        _voiceCoach.muted = !_voiceCoach.muted;
                      }),
                      child: Icon(
                        _voiceCoach.muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: _voiceCoach.muted
                            ? PhysioColors.terracotta
                            : PhysioColors.spruce,
                      ),
                    ),
                  ),
                ),
              ),
              Tooltip(
                message: 'Ask Mira for help',
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: PhysioColors.sageWash,
                      foregroundColor: PhysioColors.spruceDark,
                      side: const BorderSide(color: PhysioColors.sageBorder),
                    ),
                    onPressed: () => showMiraHelpSheet(context),
                    icon: const Icon(Icons.support_agent_rounded, size: 20),
                    label: const Text(
                      'Ask Mira',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCameraTrackingStage(
    BuildContext context,
    ClinicianPrescription prescription, {
    required bool compactPip,
  }) {
    final hasFault = _snapshot.activeFault != null;
    final isAborted = _snapshot.phase == FsmPhase.aborted;
    final isLiveWebcam = _activeMode == PoseStreamMode.liveWebcam;

    final stageHeaderBar = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _TrackingModeToggle(
          activeMode: _activeMode,
          onSelectWebcam: () =>
              _activateLiveWebcam(fallbackToDemoOnFailure: true),
          onSelectDemo: () => _activateGuidedDemo(),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: PhysioColors.hudObsidian.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _snapshot.isOccluded
                  ? PhysioColors.hudAmber
                  : PhysioColors.hudMint.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _snapshot.isOccluded
                      ? PhysioColors.hudAmber
                      : PhysioColors.hudMint,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  _startingCamera
                      ? 'INITIALIZING RAM CAMERA...'
                      : _snapshot.isOccluded
                          ? 'VISIBILITY < 65% · PAUSED'
                          : isLiveWebcam
                              ? 'LIVE 3D · FULL MODEL'
                              : 'GUIDED 3D STUDIO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PhysioTheme.telemetry(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _snapshot.isOccluded
                        ? PhysioColors.hudAmber
                        : PhysioColors.hudMint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: isLiveWebcam ? const Color(0xFF19201D) : PhysioColors.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasFault || isAborted
              ? PhysioColors.terracotta
              : PhysioColors.borderStrong,
          width: hasFault || isAborted ? 2.2 : 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live Webcam Layer (RAM-only MediaPipe Full 3D) OR Intuitive Split Guided Demo Studio
          if (isLiveWebcam) ...[
            if (kIsWeb)
              HtmlElementView(viewType: _poseService.webVideoViewType)
            else
              const _StudioStageBackdrop(),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SkeletonPainter(
                    frame: _latestFrame,
                    snapshot: _snapshot,
                    mirrorX: false,
                    protocol: _protocol,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: stageHeaderBar,
            ),
          ] else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  decoration: const BoxDecoration(
                    color: PhysioColors.white,
                    border: Border(
                      bottom: BorderSide(color: PhysioColors.border, width: 1),
                    ),
                  ),
                  child: stageHeaderBar,
                ),
                Expanded(
                  child: GuidedDemoStage(
                    protocol: _protocol,
                    prescription: prescription,
                    frame: _latestFrame,
                    snapshot: _snapshot,
                    language: ref.watch(languageProvider),
                    isAborted: isAborted,
                  ),
                ),
              ],
            ),

          // 4. Calm Camera Recovery Notice (Live Webcam mode only so Guided Demo coaching stays unobstructed)
          if (isLiveWebcam && _cameraNotice != null && !_snapshot.isOccluded && !isAborted)
            Positioned(
              left: 12,
              right: _showCoachPip ? (compactPip ? 116 : 146) : 12,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: PhysioColors.hudObsidian.withValues(alpha: 0.84),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PhysioColors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: PhysioColors.hudMint,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _cameraNotice!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 5. Compact Translucent Occlusion Pill (non-blocking top banner in Live Webcam mode)
          if (isLiveWebcam && _snapshot.isOccluded && !isAborted)
            Positioned(
              left: 12,
              right: 12,
              top: compactPip ? 96 : 62,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: PhysioColors.hudObsidian.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PhysioColors.hudAmber.withValues(alpha: 0.7),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.accessibility_new_rounded,
                      color: PhysioColors.hudAmber,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.of(ref.watch(languageProvider))
                            .looseClothingBanner,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 6. Translucent In-Camera Rep Counter & Phase Overlay (Live Webcam mode)
          // Lets the patient see reps, phase, angle, and hold progress directly over
          // the full-screen camera view with glass-obsidian transparency.
          if (isLiveWebcam && !isAborted)
            Positioned(
              left: 12,
              bottom: 12,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compactPip ? 210 : 250),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compactPip ? 12 : 14,
                    vertical: compactPip ? 10 : 12,
                  ),
                  decoration: BoxDecoration(
                    color: PhysioColors.hudObsidian.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasFault
                          ? PhysioColors.terracotta.withValues(alpha: 0.85)
                          : Colors.white.withValues(alpha: 0.18),
                      width: 1.1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _FsmPhasePill(
                            phase: _snapshot.phase,
                            hasFault: hasFault,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${_snapshot.primaryAngleDeg.toStringAsFixed(0)}°',
                            style: PhysioTheme.telemetry(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              _snapshot.totalCompletedReps
                                  .toString()
                                  .padLeft(2, '0'),
                              style: PhysioTheme.telemetry(
                                fontSize: compactPip ? 44 : 52,
                                fontWeight: FontWeight.w800,
                                color: hasFault
                                    ? PhysioColors.hudAmber
                                    : PhysioColors.hudMint,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              '/${_snapshot.targetReps.toString().padLeft(2, '0')}',
                              style: PhysioTheme.telemetry(
                                fontSize: compactPip ? 20 : 24,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'CLEAN ${_snapshot.cleanReps} · COMP ${_snapshot.compensatedReps} · OFFLINE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PhysioTheme.telemetry(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      if (_snapshot.phase == FsmPhase.isoHold) ...[
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            minHeight: 4,
                            value: (_snapshot.holdElapsedSec /
                                    (_snapshot.holdTargetSec <= 0
                                        ? 1.0
                                        : _snapshot.holdTargetSec))
                                .clamp(0.0, 1.0),
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            valueColor: const AlwaysStoppedAnimation(
                              PhysioColors.hudMint,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          // 7. Compact Translucent Coach Mira PiP + Quick In-Camera STOP Control (Live Webcam)
          if (isLiveWebcam && !isAborted)
            Positioned(
              right: 12,
              bottom: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (_showCoachPip)
                    _CoachMiraPipCard(
                      protocol: _protocol,
                      playing: !isAborted,
                      compact: compactPip,
                      onToggleHide: () => setState(() => _showCoachPip = false),
                    )
                  else
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            PhysioColors.paper.withValues(alpha: 0.88),
                        foregroundColor: PhysioColors.spruceDark,
                        minimumSize: const Size(44, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => setState(() => _showCoachPip = true),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text(
                        'Mira',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  if (compactPip) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              PhysioColors.terracotta.withValues(alpha: 0.92),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(88, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _handleEmergencyAbort(
                          reason: 'mobile_camera_stop_button',
                        ),
                        icon: const Icon(Icons.stop_circle_rounded, size: 18),
                        label: const Text(
                          'STOP',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // 7. Emergency Abort Calm Overlay
          if (isAborted)
            Positioned.fill(
              child: Container(
                color: PhysioColors.hudObsidian.withValues(alpha: 0.84),
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: PhysioColors.paper,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: PhysioColors.terracotta,
                            width: 1.6,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.pause_circle_filled_rounded,
                              color: PhysioColors.terracotta,
                              size: 40,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppStrings.of(ref.watch(languageProvider))
                                  .exerciseStoppedSafely,
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.of(ref.watch(languageProvider))
                                  .restCalmBreath,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 15),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _finishAndOpenDoctorCard,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    AppStrings.of(ref.watch(languageProvider))
                                        .ratePainViewCard,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _resetAndResumeSet,
                                child: Text(
                                  AppStrings.of(ref.watch(languageProvider))
                                      .startFreshSet,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFloorHudPanel(
    BuildContext context, {
    required SupportedLanguage language,
    required double pitchDeg,
    required ClinicianPrescription prescription,
    required String liveCueText,
  }) {
    final completedReps = _snapshot.totalCompletedReps;
    final repStr =
        '${completedReps.toString().padLeft(2, '0')}/${_snapshot.targetReps.toString().padLeft(2, '0')}';
    final hasFault = _snapshot.activeFault != null;
    final isOccluded = _snapshot.isOccluded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. High-Contrast 6-Foot Obsidian Rep Counter (#141A17) — Slide 6 signature!
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          decoration: BoxDecoration(
            color: PhysioColors.hudObsidian,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: hasFault
                  ? PhysioColors.terracotta
                  : PhysioColors.spruce.withValues(alpha: 0.65),
              width: hasFault ? 2.0 : 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _FsmPhasePill(phase: _snapshot.phase, hasFault: hasFault),
                  Text(
                    'CLEAN ${_snapshot.cleanReps} · COMP ${_snapshot.compensatedReps}',
                    style: PhysioTheme.telemetry(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: PhysioColors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  repStr,
                  style: PhysioTheme.telemetry(
                    fontSize: 80,
                    fontWeight: FontWeight.w700,
                    color: hasFault
                        ? PhysioColors.hudAmber
                        : PhysioColors.hudMint,
                    height: 1.0,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_protocol.primaryJointLabel}: ${_snapshot.primaryAngleDeg.toStringAsFixed(0)}°  ·  '
                'HOLD ${_snapshot.holdElapsedSec.toStringAsFixed(1)}s / ${_snapshot.holdTargetSec.toStringAsFixed(1)}s',
                style: PhysioTheme.telemetry(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: PhysioColors.white.withValues(alpha: 0.92),
                ),
              ),
              const SizedBox(height: 12),
              // Rising depth progress gauge
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 10,
                  value: _snapshot.depthProgress.clamp(0.0, 1.0),
                  backgroundColor: PhysioColors.white.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    hasFault ? PhysioColors.terracotta : PhysioColors.hudMint,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2. IMU Tilt Lock Card (#F2EFE7 stone)
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: PhysioColors.stone,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PhysioColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.screen_rotation_alt_rounded,
                        size: 18,
                        color: PhysioColors.spruce,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        AppStrings.of(language).imuTiltLockCaps,
                        style: PhysioTheme.telemetry(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: PhysioColors.slate,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: PhysioColors.sageWash,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: PhysioColors.sageBorder),
                    ),
                    child: Text(
                      'Pitch +${pitchDeg.toStringAsFixed(1)}° Fixed',
                      style: PhysioTheme.telemetry(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: PhysioColors.spruceDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _AngleCompareChip(
                      label: 'Naive 2D',
                      angleText:
                          '${_snapshot.naive2dAngleDeg.toStringAsFixed(0)}°',
                      isCorrected: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AngleCompareChip(
                      label: 'Deskewed 3D',
                      angleText:
                          '${_snapshot.primaryAngleDeg.toStringAsFixed(0)}°',
                      isCorrected: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      kIsWeb
                          ? 'Simulated IMU Tilt (Desktop Demo)'
                          : 'Calibrated Floor Pitch Tilt',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: PhysioColors.slate,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                    ),
                  ),
                  Text(
                    '0°–20°',
                    style: PhysioTheme.telemetry(
                      fontSize: 11.5,
                      color: PhysioColors.muted,
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: PhysioColors.spruce,
                  inactiveTrackColor: PhysioColors.borderStrong,
                  thumbColor: PhysioColors.spruce,
                  trackHeight: 5,
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 16),
                ),
                child: Slider(
                  value: pitchDeg.clamp(0.0, 20.0),
                  min: 0.0,
                  max: 20.0,
                  divisions: 200,
                  onChanged: (v) {
                    ref.read(calibratedImuPitchProvider.notifier).state =
                        double.parse(v.toStringAsFixed(1));
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 3. Form Guard Card (Sage Wash when clean -> Clay Wash + Terracotta border on fault)
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: hasFault
                ? PhysioColors.clayWash
                : isOccluded
                    ? PhysioColors.stone
                    : PhysioColors.sageWash,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hasFault
                  ? PhysioColors.terracotta
                  : isOccluded
                      ? PhysioColors.borderStrong
                      : PhysioColors.sageBorder,
              width: hasFault ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                hasFault
                    ? Icons.warning_amber_rounded
                    : isOccluded
                        ? Icons.visibility_off_outlined
                        : Icons.verified_rounded,
                color: hasFault
                    ? PhysioColors.terracotta
                    : isOccluded
                        ? PhysioColors.slate
                        : PhysioColors.spruce,
                size: 24,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasFault
                          ? 'FORM GUARD · PRIORITY ${_snapshot.activeFault!.priority} (${_snapshot.activeFault!.label.toUpperCase()})'
                          : isOccluded
                              ? 'OCCLUSION GUARD · SCORING PAUSED'
                              : 'FORM GUARD · ALIGNED & SAFE',
                      style: PhysioTheme.telemetry(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: hasFault
                            ? PhysioColors.terracotta
                            : isOccluded
                                ? PhysioColors.slate
                                : PhysioColors.spruceDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasFault
                          ? liveCueText
                          : isOccluded
                              ? 'Loose clothing covering a joint (<65% visibility) — turn 30° diagonal.'
                              : 'Dev ${_snapshot.valgusOrPrimaryDevDeg.toStringAsFixed(1)}° '
                                  '(< ${_protocol.primaryFaultThresholdDeg.toStringAsFixed(0)}°) · '
                                  'Safe ROM ≤ ${prescription.safeRomCeilingDeg.toStringAsFixed(0)}°',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: PhysioColors.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            height: 1.38,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 4. Live Audio Out Strip (Exact Regional Cue Text + Depth Chime Indicator)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: PhysioColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PhysioColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.graphic_eq_rounded,
                        size: 18,
                        color: PhysioColors.spruce,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          '${AppStrings.of(language).liveAudioOutCaps} · ${language.fullName}',
                          overflow: TextOverflow.ellipsis,
                          style: PhysioTheme.telemetry(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: PhysioColors.slate,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _voiceCoach.muted
                          ? PhysioColors.stone
                          : PhysioColors.sageWash,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _voiceCoach.muted
                          ? AppStrings.of(language).audioMuted
                          : AppStrings.of(language).depthChimeActive,
                      style: PhysioTheme.telemetry(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _voiceCoach.muted
                            ? PhysioColors.slate
                            : PhysioColors.spruce,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      '“$liveCueText”',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: PhysioColors.ink,
                            height: 1.4,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Speak cue now',
                    child: IconButton(
                      onPressed: () => _voiceCoach.speakCueKey(
                        _currentCueKey,
                        language,
                        urgent: true,
                      ),
                      icon: const Icon(
                        Icons.play_circle_outline_rounded,
                        color: PhysioColors.spruce,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 5. Giant 64 dp Terracotta Emergency STOP Button
        SizedBox(
          width: double.infinity,
          height: 64,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: PhysioColors.terracotta,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 64),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => _handleEmergencyAbort(reason: 'manual_stop_button'),
            icon: const Icon(Icons.stop_circle_outlined, size: 26),
            label: Text(
              ClinicalCues.emergencyStopLabel(language),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // 6. Finish & Doctor Card CTA
        SizedBox(
          width: double.infinity,
          height: 56,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              backgroundColor: PhysioColors.white,
              foregroundColor: PhysioColors.spruceDark,
              side: const BorderSide(color: PhysioColors.spruce, width: 1.4),
            ),
            onPressed: _finishAndOpenDoctorCard,
            icon: const Icon(Icons.assignment_turned_in_outlined, size: 22),
            label: Text(
              completedReps > 0
                  ? '${AppStrings.of(language).finishDoctorCard} ($completedReps)'
                  : AppStrings.of(language).finishDoctorCard,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickTestControlsBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: PhysioColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PhysioColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () =>
                setState(() => _showQuickControls = !_showQuickControls),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.science_outlined,
                    size: 18,
                    color: PhysioColors.spruce,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Quick Test Controls',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Text(
                    _showQuickControls ? 'Hide' : 'Show',
                    style: PhysioTheme.telemetry(
                      fontSize: 11.5,
                      color: PhysioColors.slate,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _showQuickControls
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: PhysioColors.slate,
                  ),
                ],
              ),
            ),
          ),
          if (_showQuickControls) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _QuickTestActionChip(
                  label: 'Simulate Clean Rep',
                  icon: Icons.check_circle_outline_rounded,
                  isWarning: false,
                  onTap: () =>
                      _triggerQuickTestScenario(DemoFaultInjection.cleanRep),
                ),
                _QuickTestActionChip(
                  label: 'Inject 14° Valgus',
                  icon: Icons.warning_amber_rounded,
                  isWarning: true,
                  onTap: () =>
                      _triggerQuickTestScenario(DemoFaultInjection.kneeValgus),
                ),
                _QuickTestActionChip(
                  label: 'Test Loose Clothing (<0.65)',
                  icon: Icons.visibility_off_outlined,
                  isWarning: false,
                  onTap: () => _triggerQuickTestScenario(
                    DemoFaultInjection.looseClothingOcclusion,
                  ),
                ),
                _QuickTestActionChip(
                  label: 'Test Safe ROM Breach',
                  icon: Icons.gpp_maybe_outlined,
                  isWarning: true,
                  onTap: () => _triggerQuickTestScenario(
                    DemoFaultInjection.safeRomBreach,
                  ),
                ),
                _QuickTestActionChip(
                  label: 'Say "Stop / रुको"',
                  icon: Icons.mic_rounded,
                  isWarning: true,
                  onTap: _simulateVoiceAbortPhrase,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TrackingModeToggle extends StatelessWidget {
  const _TrackingModeToggle({
    required this.activeMode,
    required this.onSelectWebcam,
    required this.onSelectDemo,
  });

  final PoseStreamMode activeMode;
  final VoidCallback onSelectWebcam;
  final VoidCallback onSelectDemo;

  @override
  Widget build(BuildContext context) {
    final isWebcam = activeMode == PoseStreamMode.liveWebcam;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: PhysioColors.hudObsidian.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PhysioColors.white.withValues(alpha: 0.16)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ModeChip(
              label: 'Live Webcam',
              icon: Icons.videocam_outlined,
              selected: isWebcam,
              onTap: onSelectWebcam,
            ),
            const SizedBox(width: 4),
            _ModeChip(
              label: 'Guided Demo',
              icon: Icons.accessibility_new_rounded,
              selected: !isWebcam,
              onTap: onSelectDemo,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? PhysioColors.spruce : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected
                    ? Colors.white
                    : PhysioColors.white.withValues(alpha: 0.72),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : PhysioColors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoachMiraPipCard extends StatelessWidget {
  const _CoachMiraPipCard({
    required this.protocol,
    required this.playing,
    required this.compact,
    required this.onToggleHide,
  });

  final ExerciseProtocol protocol;
  final bool playing;
  final bool compact;
  final VoidCallback onToggleHide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 92 : 132,
      decoration: BoxDecoration(
        color: PhysioColors.paper.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 1.1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                height: compact ? 84 : 114,
                width: double.infinity,
                color: PhysioColors.paper,
                padding: const EdgeInsets.all(4),
                child: AnimatedMiraCoach(
                  protocol: protocol,
                  playing: playing,
                  compact: true,
                  showPhasePill: false,
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: InkWell(
                  onTap: onToggleHide,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: PhysioColors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: PhysioColors.slate,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            color: PhysioColors.sageWash,
            child: Text(
              'Target Form · Mira',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PhysioTheme.telemetry(
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: FontWeight.w700,
                color: PhysioColors.spruceDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FsmPhasePill extends StatelessWidget {
  const _FsmPhasePill({
    required this.phase,
    required this.hasFault,
  });

  final FsmPhase phase;
  final bool hasFault;

  @override
  Widget build(BuildContext context) {
    final color = hasFault || phase == FsmPhase.aborted
        ? PhysioColors.terracotta
        : phase == FsmPhase.isoHold
            ? PhysioColors.hudMint
            : PhysioColors.spruce;
    final textColor =
        phase == FsmPhase.isoHold && !hasFault ? PhysioColors.hudObsidian : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        phase.wireValue.replaceAll('_', ' '),
        style: PhysioTheme.telemetry(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _AngleCompareChip extends StatelessWidget {
  const _AngleCompareChip({
    required this.label,
    required this.angleText,
    required this.isCorrected,
  });

  final String label;
  final String angleText;
  final bool isCorrected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isCorrected ? PhysioColors.sageWash : PhysioColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCorrected ? PhysioColors.sageBorder : PhysioColors.border,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isCorrected
                        ? PhysioColors.spruceDark
                        : PhysioColors.slate,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            angleText,
            style: PhysioTheme.telemetry(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isCorrected ? PhysioColors.spruce : PhysioColors.terracotta,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTestActionChip extends StatelessWidget {
  const _QuickTestActionChip({
    required this.label,
    required this.icon,
    required this.isWarning,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isWarning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isWarning ? PhysioColors.clayWash : PhysioColors.sageWash,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  isWarning ? PhysioColors.clayBorder : PhysioColors.sageBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color:
                    isWarning ? PhysioColors.terracotta : PhysioColors.spruce,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isWarning
                        ? PhysioColors.terracotta
                        : PhysioColors.spruceDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioStageBackdrop extends StatelessWidget {
  const _StudioStageBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _StudioGridPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _StudioGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1F2723), Color(0xFF141A17)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle architectural vertical & floor clearance grid lines
    final gridPaint = Paint()
      ..color = PhysioColors.hudMint.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    const step = 42.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Center plumb gravity reference axis
    final plumbPaint = Paint()
      ..color = PhysioColors.hudMint.withValues(alpha: 0.14)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.12),
      Offset(size.width * 0.5, size.height * 0.90),
      plumbPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
