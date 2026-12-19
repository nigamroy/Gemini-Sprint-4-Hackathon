import '../biomechanics/clinical_fsm.dart';
import '../core/models/protocol_models.dart';

/// Decision returned by [VoiceCueCadenceController.evaluate] for a single frame.
class VoiceDispatchDecision {
  const VoiceDispatchDecision({
    required this.shouldSpeak,
    this.cueKey,
    this.plainText,
    this.urgent = false,
    this.playFaultChime = false,
    this.playCalibrationChime = false,
  });

  static const VoiceDispatchDecision silent =
      VoiceDispatchDecision(shouldSpeak: false);

  final bool shouldSpeak;
  final String? cueKey;
  final String? plainText;
  final bool urgent;
  final bool playFaultChime;
  final bool playCalibrationChime;
}

/// Calm, non-nagging clinical voice coaching cadence controller.
///
/// Design goals:
/// - **Zero repetitive occlusion nagging**: Speaks `OCCLUSION_PROMPT` at most
///   ONCE per continuous occlusion episode (after a 600 ms stability debounce)
///   and never repeats while continuously occluded. Re-arms only after the user
///   returns to clear full-body framing for >= 3.0 s AND >= 20 s have passed.
/// - **No repetitive fault spamming**: Speaks on the first detection of a form
///   issue, backs off to 9.0 s if the exact same fault persists, and caps at
///   2 reminders per continuous streak until form clears or a rep finishes.
/// - **Never clips normal sentences**: Defers non-urgent cues while Coach Mira
///   is still finishing an active sentence.
/// - **Uncompromised Priority 1 Safety**: `PAIN_ROM_LIMIT` and emergency abort
///   always interrupt immediately (`urgent: true`).
class VoiceCueCadenceController {
  static const int occlusionDebounceMs = 600;
  static const int occlusionRearmClearMs = 3000;
  static const int occlusionMinIntervalMs = 20000;

  static const int priority1CooldownMs = 1200;
  static const int distinctFaultFloorMs = 2500;
  static const int sameFaultBackoffMs = 9000;
  static const int maxSameFaultStreakSpeaks = 2;
  static const int goodRepRiseFloorMs = 3500;

  bool _readyAnnounced = false;
  int _lastSpokenAtMs = 0;
  String? _lastSpokenCueKey;

  // Occlusion episode state
  int? _occlusionStartedAtMs;
  int? _clearFramingSinceMs;
  bool _occlusionSpokenThisEpisode = false;
  int _lastOcclusionSpokenAtMs = -999999;

  // Repeated non-urgent fault streak state
  String? _activeFaultStreakKey;
  int _activeFaultStreakCount = 0;

  void reset() {
    _readyAnnounced = false;
    _lastSpokenAtMs = 0;
    _lastSpokenCueKey = null;
    _occlusionStartedAtMs = null;
    _clearFramingSinceMs = null;
    _occlusionSpokenThisEpisode = false;
    _lastOcclusionSpokenAtMs = -999999;
    _activeFaultStreakKey = null;
    _activeFaultStreakCount = 0;
  }

  /// Evaluates whether Coach Mira should speak on this frame.
  VoiceDispatchDecision evaluate({
    required BiomechanicsSnapshot snapshot,
    required int nowMs,
    required bool isCurrentlySpeaking,
  }) {
    // 1. Track clean framing recovery so occlusion re-arms ONLY after genuine
    //    re-framing (>= 3 s continuous visibility) instead of nagging forever.
    if (snapshot.isOccluded) {
      _clearFramingSinceMs = null;
      _occlusionStartedAtMs ??= nowMs;
    } else {
      _occlusionStartedAtMs = null;
      _clearFramingSinceMs ??= nowMs;
      if (_occlusionSpokenThisEpisode &&
          (nowMs - _clearFramingSinceMs!) >= occlusionRearmClearMs) {
        _occlusionSpokenThisEpisode = false;
      }
    }

    // Clear fault streak when form is clean or a rep finishes.
    if (snapshot.activeFault == null) {
      _activeFaultStreakKey = null;
      _activeFaultStreakCount = 0;
    }

    final cueKey = snapshot.activeCueKey;
    if (cueKey == null || cueKey.isEmpty) {
      return VoiceDispatchDecision.silent;
    }

    // 2. Priority 1 Safe ROM Limit: ALWAYS urgent & interrupts immediately.
    if (cueKey == 'PAIN_ROM_LIMIT') {
      final elapsed = nowMs - _lastSpokenAtMs;
      if (elapsed >= priority1CooldownMs ||
          _lastSpokenCueKey != 'PAIN_ROM_LIMIT') {
        _lastSpokenAtMs = nowMs;
        _lastSpokenCueKey = cueKey;
        return const VoiceDispatchDecision(
          shouldSpeak: true,
          cueKey: 'PAIN_ROM_LIMIT',
          urgent: true,
          playFaultChime: true,
        );
      }
      return VoiceDispatchDecision.silent;
    }

    // 3. Emergency Abort Ack: ALWAYS urgent.
    if (cueKey == 'VOICE_ABORT_ACK') {
      if (_lastSpokenCueKey != 'VOICE_ABORT_ACK') {
        _lastSpokenAtMs = nowMs;
        _lastSpokenCueKey = cueKey;
        return const VoiceDispatchDecision(
          shouldSpeak: true,
          cueKey: 'VOICE_ABORT_ACK',
          urgent: true,
        );
      }
      return VoiceDispatchDecision.silent;
    }

    // 4. Never cut off Coach Mira mid-sentence for non-urgent guidance.
    if (isCurrentlySpeaking) {
      return VoiceDispatchDecision.silent;
    }

    // 5. Loose-clothing / framing occlusion: speak ONCE calmly per episode,
    //    only after 600 ms stability debounce, with >= 20 s global spacing.
    if (cueKey == 'OCCLUSION_PROMPT') {
      final occludedForMs = _occlusionStartedAtMs == null
          ? 0
          : (nowMs - _occlusionStartedAtMs!);
      final sinceLastOcclusion = nowMs - _lastOcclusionSpokenAtMs;

      if (!_occlusionSpokenThisEpisode &&
          occludedForMs >= occlusionDebounceMs &&
          sinceLastOcclusion >= occlusionMinIntervalMs) {
        _occlusionSpokenThisEpisode = true;
        _lastOcclusionSpokenAtMs = nowMs;
        _lastSpokenAtMs = nowMs;
        _lastSpokenCueKey = cueKey;
        return const VoiceDispatchDecision(
          shouldSpeak: true,
          cueKey: 'OCCLUSION_PROMPT',
        );
      }
      return VoiceDispatchDecision.silent;
    }

    // 6. Calibration ready confirmation: speak ONCE at session start.
    if (cueKey == 'CALIBRATED_READY') {
      if (!_readyAnnounced) {
        _readyAnnounced = true;
        _lastSpokenAtMs = nowMs;
        _lastSpokenCueKey = cueKey;
        return const VoiceDispatchDecision(
          shouldSpeak: true,
          cueKey: 'CALIBRATED_READY',
          playCalibrationChime: true,
        );
      }
      return VoiceDispatchDecision.silent;
    }

    // 7. Positive rep-rise guidance: warm encouragement, calm spacing.
    if (cueKey == 'GOOD_REP_RISE') {
      if ((nowMs - _lastSpokenAtMs) >= goodRepRiseFloorMs) {
        _lastSpokenAtMs = nowMs;
        _lastSpokenCueKey = cueKey;
        return const VoiceDispatchDecision(
          shouldSpeak: true,
          cueKey: 'GOOD_REP_RISE',
        );
      }
      return VoiceDispatchDecision.silent;
    }

    // 8. Priority 2-4 non-urgent form corrections: smart anti-nagging backoff.
    if (snapshot.activeFault != null &&
        snapshot.activeFault != ClinicalFaultType.painRomLimit) {
      final sameStreak = _activeFaultStreakKey == cueKey;
      final elapsed = nowMs - _lastSpokenAtMs;

      if (!sameStreak) {
        // First detection of this fault: speak after 2.5 s global floor.
        if (elapsed >= distinctFaultFloorMs || _lastSpokenAtMs == 0) {
          _activeFaultStreakKey = cueKey;
          _activeFaultStreakCount = 1;
          _lastSpokenAtMs = nowMs;
          _lastSpokenCueKey = cueKey;
          return VoiceDispatchDecision(
            shouldSpeak: true,
            cueKey: cueKey,
            playFaultChime: true,
          );
        }
      } else if (_activeFaultStreakCount < maxSameFaultStreakSpeaks &&
          elapsed >= sameFaultBackoffMs) {
        // At most one calm follow-up reminder after 9.0 s if still uncorrected.
        _activeFaultStreakCount += 1;
        _lastSpokenAtMs = nowMs;
        _lastSpokenCueKey = cueKey;
        return VoiceDispatchDecision(
          shouldSpeak: true,
          cueKey: cueKey,
          playFaultChime: true,
        );
      }
    }

    return VoiceDispatchDecision.silent;
  }

  /// Marks that a milestone encouragement phrase was just spoken so normal
  /// cues leave breathing room right after it.
  void noteEncouragementSpoken(int nowMs) {
    _lastSpokenAtMs = nowMs;
    _lastSpokenCueKey = 'MILESTONE_PRAISE';
  }
}
