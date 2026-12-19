import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Natural, flowing Web Speech synthesizer for Chrome/Safari/Edge.
/// Primary tier: plays cached studio-grade neural Indian female voices
/// (en-IN-NeerjaNeural, hi-IN-SwaraNeural, ta-IN-PallaviNeural,
/// te-IN-ShrutiNeural, kn-IN-SapnaNeural) from the local FastAPI TTS cache.
/// Offline tier: seamlessly falls back to browser SpeechSynthesis with neural
/// voice ranking whenever offline / in Airplane Mode.
class NaturalWebSpeech {
  NaturalWebSpeech() {
    _warmUpVoices();
  }

  static const String _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  List<web.SpeechSynthesisVoice> _cachedVoices = const [];
  Timer? _speakTimer;
  Timer? _playingGuardTimer;
  web.HTMLAudioElement? _activeAudio;
  bool _audioPlaying = false;

  /// True while a neural audio clip or browser speech utterance is actively playing.
  bool get isSpeaking {
    if (_audioPlaying) return true;
    try {
      return web.window.speechSynthesis.speaking;
    } catch (_) {
      return false;
    }
  }

  void _warmUpVoices() {
    try {
      final synth = web.window.speechSynthesis;
      _refreshVoices(synth);
      synth.setProperty(
        'onvoiceschanged'.toJS,
        (() => _refreshVoices(synth)).toJS,
      );
    } catch (_) {}
  }

  void _refreshVoices(web.SpeechSynthesis synth) {
    try {
      _cachedVoices = synth.getVoices().toDart;
    } catch (_) {}
  }

  /// Cleans telemetry separators (`—`, `·`, `|`) into soft natural breathing
  /// commas so speech flows naturally in one breath.
  static String formatForNaturalSpeech(String raw) {
    return raw
        .replaceAll(' — ', ', ')
        .replaceAll('—', ', ')
        .replaceAll(' · ', ', ')
        .replaceAll(' | ', ', ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  web.SpeechSynthesisVoice? _pickBestVoice(String bcp47) {
    try {
      final synth = web.window.speechSynthesis;
      if (_cachedVoices.isEmpty) {
        _refreshVoices(synth);
      }
      if (_cachedVoices.isEmpty) return null;

      final targetFull = bcp47.toLowerCase();
      final targetLang = targetFull.split('-').first;

      web.SpeechSynthesisVoice? best;
      int bestScore = -1000;

      for (final voice in _cachedVoices) {
        final vLang = voice.lang.toLowerCase().replaceAll('_', '-');
        final vName = voice.name.toLowerCase();

        final exactLocale = vLang == targetFull;
        final sameLang = vLang == targetLang || vLang.startsWith('$targetLang-');
        if (!sameLang) continue;

        int score = exactLocale ? 50 : 30;
        if (vName.contains('google')) score += 60;
        if (vName.contains('natural') || vName.contains('neural')) score += 55;
        if (vName.contains('premium') || vName.contains('enhanced')) score += 50;
        if (vName.contains('siri')) score += 45;

        const preferredNames = [
          'swara', 'neerja', 'isha', 'lekha', 'veena', 'vani', 'pallavi',
          'shruti', 'sapna', 'samantha', 'karen', 'moira',
          'uk english female', 'us english',
        ];
        for (final p in preferredNames) {
          if (vName.contains(p)) {
            score += 25;
            break;
          }
        }

        const roboticNames = [
          'espeak', 'albert', 'bad news', 'bahh', 'bells', 'boing', 'bubbles',
          'cellos', 'fred', 'good news', 'jester', 'organ', 'trinoids',
          'whisper', 'zarvox', 'eloquence',
        ];
        for (final r in roboticNames) {
          if (vName.contains(r)) {
            score -= 100;
            break;
          }
        }

        if (score > bestScore) {
          bestScore = score;
          best = voice;
        }
      }
      return best;
    } catch (_) {
      return null;
    }
  }

  void _speakOfflineBrowser(String smoothText, String bcp47, bool urgent) {
    try {
      final synth = web.window.speechSynthesis;
      _speakTimer?.cancel();
      if (urgent || synth.speaking || synth.pending) {
        synth.cancel();
      }
      _speakTimer = Timer(const Duration(milliseconds: 35), () {
        try {
          final utterance = web.SpeechSynthesisUtterance(smoothText);
          final bestVoice = _pickBestVoice(bcp47);
          if (bestVoice != null) {
            utterance.voice = bestVoice;
            utterance.lang = bestVoice.lang;
          } else {
            utterance.lang = bcp47;
          }
          final isGoogleVoice =
              bestVoice != null && bestVoice.name.toLowerCase().contains('google');
          utterance.rate = isGoogleVoice ? 0.99 : 1.02;
          utterance.pitch = 1.02;
          utterance.volume = 1.0;
          synth.speak(utterance);
        } catch (_) {}
      });
    } catch (_) {}
  }

  bool speak(
    String rawText, {
    required String bcp47,
    required bool urgent,
  }) {
    final smoothText = formatForNaturalSpeech(rawText);
    if (smoothText.isEmpty) return false;

    // Never clip Coach Mira mid-sentence for non-urgent coaching cues.
    if (!urgent && isSpeaking) {
      return true;
    }

    try {
      stop();
      final langCode = bcp47.split('-').first.toLowerCase();
      final uri = Uri.parse('$_apiBaseUrl/api/v1/tts/speak').replace(
        queryParameters: {'lang': langCode, 'text': smoothText},
      );

      final audio = web.HTMLAudioElement();
      audio.src = uri.toString();
      audio.preload = 'auto';
      _activeAudio = audio;
      _audioPlaying = true;

      _playingGuardTimer?.cancel();
      _playingGuardTimer = Timer(const Duration(milliseconds: 5500), () {
        if (_activeAudio == audio) {
          _audioPlaying = false;
        }
      });

      void clearPlayback() {
        if (_activeAudio == audio) {
          _audioPlaying = false;
          _activeAudio = null;
          _playingGuardTimer?.cancel();
        }
      }

      audio.setProperty('onended'.toJS, ((JSAny? _) => clearPlayback()).toJS);
      audio.setProperty('onpause'.toJS, ((JSAny? _) => clearPlayback()).toJS);

      bool fellBack = false;
      void fallbackToOffline() {
        if (fellBack) return;
        fellBack = true;
        clearPlayback();
        _speakOfflineBrowser(smoothText, bcp47, urgent);
      }

      audio.setProperty(
        'onerror'.toJS,
        ((JSAny? _) => fallbackToOffline()).toJS,
      );

      final playPromise = audio.play();
      playPromise.toDart.catchError((Object _) {
        fallbackToOffline();
        return null;
      });
      return true;
    } catch (_) {
      _speakOfflineBrowser(smoothText, bcp47, urgent);
      return true;
    }
  }

  void stop() {
    _speakTimer?.cancel();
    _playingGuardTimer?.cancel();
    _audioPlaying = false;
    try {
      _activeAudio?.pause();
      _activeAudio?.currentTime = 0;
      _activeAudio = null;
    } catch (_) {}
    try {
      web.window.speechSynthesis.cancel();
    } catch (_) {}
  }

  void dispose() {
    stop();
  }
}
