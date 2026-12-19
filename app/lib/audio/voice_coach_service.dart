import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/i18n/clinical_cues.dart';
import '../core/models/protocol_models.dart';
import 'depth_chime_stub.dart'
    if (dart.library.js_interop) 'depth_chime_web.dart';
import 'web_speech_stub.dart'
    if (dart.library.js_interop) 'web_speech_natural.dart';

/// Offline-first 5-language clinical voice coach + eyes-free depth chime controller.
/// Uses NaturalWebSpeech on Web to select smooth neural/Google/enhanced voices
/// with flowing conversational phrasing (never robotic word-by-word reading),
/// and FlutterTts on native Android/iOS.
class VoiceCoachService {
  VoiceCoachService({FlutterTts? tts})
      : _tts = tts,
        _chime = DepthChimeSynthesizer(),
        _webSpeech = NaturalWebSpeech();

  FlutterTts? _tts;
  final DepthChimeSynthesizer _chime;
  final NaturalWebSpeech _webSpeech;

  bool _muted = false;
  bool _initialized = false;
  bool _disposed = false;
  String? _configuredBcp47;
  String? _lastSpokenText;
  String? _lastCueKey;

  bool get muted => _muted;

  set muted(bool value) {
    _muted = value;
    if (value) {
      stopSpeaking();
    }
  }

  String? get lastSpokenText => _lastSpokenText;
  String? get lastCueKey => _lastCueKey;
  bool get isSpeaking => kIsWeb ? _webSpeech.isSpeaking : false;

  Future<void> _ensureNativeInitialized() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    try {
      _tts ??= FlutterTts();
      // Natural conversational speaking pace on Android/iOS.
      await _tts!.setSpeechRate(0.54);
      await _tts!.setPitch(1.02);
      await _tts!.setVolume(1.0);
    } catch (_) {
      // Headless tests / platforms without TTS plugin safely continue.
    }
  }

  /// Speaks a locked clinical cue from SPEC_LOCK.md in the active language.
  /// When [urgent] is true (Safe ROM limit or Emergency Abort), interrupts any
  /// ongoing speech immediately.
  Future<void> speakCueKey(
    String cueKey,
    SupportedLanguage language, {
    bool urgent = false,
  }) async {
    final text = ClinicalCues.voiceCue(cueKey, language);
    if (text.isEmpty) return;

    _lastCueKey = cueKey;
    _lastSpokenText = text;

    if (_muted || _disposed) return;

    await _speakInternal(text, language, urgent: urgent);
  }

  /// Speaks a short plain phrase smoothly in the active regional language.
  Future<void> speakPlainText(
    String text,
    SupportedLanguage language, {
    bool urgent = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _lastSpokenText = trimmed;
    if (_muted || _disposed) return;
    await _speakInternal(trimmed, language, urgent: urgent);
  }

  Future<void> _speakInternal(
    String text,
    SupportedLanguage language, {
    required bool urgent,
  }) async {
    final naturalText = NaturalWebSpeech.formatForNaturalSpeech(text);
    if (naturalText.isEmpty) return;

    // On Web, prefer our direct neural-voice selector for smooth phrasing.
    if (kIsWeb &&
        _webSpeech.speak(
          naturalText,
          bcp47: language.bcp47,
          urgent: urgent,
        )) {
      return;
    }

    try {
      await _ensureNativeInitialized();
      final tts = _tts;
      if (tts == null || _disposed) return;

      if (_configuredBcp47 != language.bcp47) {
        _configuredBcp47 = language.bcp47;
        await tts.setLanguage(language.bcp47);
      }
      if (urgent) {
        await tts.stop();
      }
      await tts.speak(naturalText);
    } catch (_) {
      // Silent safe fallback when running without platform TTS.
    }
  }

  void playDepthProgress(double progress01) {
    if (_muted || _disposed) return;
    _chime.playDepthTone(progress01);
  }

  void playCleanRepChime() {
    if (_muted || _disposed) return;
    _chime.playCleanRepBell();
  }

  void playFaultChime() {
    if (_muted || _disposed) return;
    _chime.playFaultWarningChime();
  }

  void playCalibrationChime() {
    if (_muted || _disposed) return;
    _chime.playCalibrationChime();
  }

  void playAbortTone() {
    if (_muted || _disposed) return;
    _chime.playAbortTone();
  }

  void stopSpeaking() {
    _webSpeech.stop();
    try {
      _tts?.stop();
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    stopSpeaking();
    _webSpeech.dispose();
    _chime.dispose();
  }
}
