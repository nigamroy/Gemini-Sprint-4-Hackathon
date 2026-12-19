import 'package:web/web.dart' as web;

/// Web Audio API synthesizer for eyes-free clinical depth feedback,
/// harmonic clean-rep completion bells, and gentle fault/abort chimes.
/// Uses package:web (zero deprecated dart:html) and fails silently if
/// AudioContext is unavailable or blocked before user interaction.
class DepthChimeSynthesizer {
  web.AudioContext? _ctx;
  int _lastDepthPulseMs = 0;

  web.AudioContext? _ensureContext() {
    try {
      final existing = _ctx;
      if (existing != null) {
        if (existing.state == 'suspended') {
          existing.resume();
        }
        return existing;
      }
      final created = web.AudioContext();
      _ctx = created;
      if (created.state == 'suspended') {
        created.resume();
      }
      return created;
    } catch (_) {
      return null;
    }
  }

  /// Gentle rising-pitch sine wave mapped across 440 Hz -> 660 Hz
  /// for eyes-free depth progress (0.0 to 1.0). Throttled to ~6 Hz so
  /// 30-60 FPS pose streams remain calm and click-free.
  void playDepthTone(double progress01) {
    final clamped = progress01.clamp(0.0, 1.0);
    if (clamped < 0.08) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastDepthPulseMs < 165) return;
    _lastDepthPulseMs = nowMs;

    final ctx = _ensureContext();
    if (ctx == null) return;

    try {
      final start = ctx.currentTime;
      final freq = 440.0 + (clamped * 220.0);

      final osc = ctx.createOscillator();
      final gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(freq, start);

      gain.gain.setValueAtTime(0.0001, start);
      gain.gain.linearRampToValueAtTime(0.065, start + 0.02);
      gain.gain.exponentialRampToValueAtTime(0.0001, start + 0.14);

      osc.connect(gain);
      gain.connect(ctx.destination);

      osc.start(start);
      osc.stop(start + 0.15);
    } catch (_) {
      // Safe no-op in restricted browser contexts.
    }
  }

  /// Warm major triad completion bell (C5 523 Hz + E5 659 Hz + G5 784 Hz)
  /// confirming a clean, controlled repetition.
  void playCleanRepBell() {
    final ctx = _ensureContext();
    if (ctx == null) return;

    const notes = <double>[523.25, 659.25, 783.99];
    try {
      final baseTime = ctx.currentTime;
      for (var i = 0; i < notes.length; i++) {
        final start = baseTime + (i * 0.045);
        final osc = ctx.createOscillator();
        final gain = ctx.createGain();

        osc.type = 'sine';
        osc.frequency.setValueAtTime(notes[i], start);

        gain.gain.setValueAtTime(0.0001, start);
        gain.gain.linearRampToValueAtTime(0.09, start + 0.02);
        gain.gain.exponentialRampToValueAtTime(0.0001, start + 0.42);

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.start(start);
        osc.stop(start + 0.44);
      }
    } catch (_) {
      // Safe no-op.
    }
  }

  /// Gentle low two-step warning chime when a Priority 1-4 clinical fault occurs.
  void playFaultWarningChime() {
    final ctx = _ensureContext();
    if (ctx == null) return;

    const freqs = <double>[293.66, 246.94];
    try {
      final baseTime = ctx.currentTime;
      for (var i = 0; i < freqs.length; i++) {
        final start = baseTime + (i * 0.12);
        final osc = ctx.createOscillator();
        final gain = ctx.createGain();

        osc.type = 'triangle';
        osc.frequency.setValueAtTime(freqs[i], start);

        gain.gain.setValueAtTime(0.0001, start);
        gain.gain.linearRampToValueAtTime(0.085, start + 0.015);
        gain.gain.exponentialRampToValueAtTime(0.0001, start + 0.18);

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.start(start);
        osc.stop(start + 0.19);
      }
    } catch (_) {
      // Safe no-op.
    }
  }

  /// Double ascending tone confirming full-body calibration lock.
  void playCalibrationChime() {
    final ctx = _ensureContext();
    if (ctx == null) return;

    const freqs = <double>[523.25, 783.99];
    try {
      final baseTime = ctx.currentTime;
      for (var i = 0; i < freqs.length; i++) {
        final start = baseTime + (i * 0.11);
        final osc = ctx.createOscillator();
        final gain = ctx.createGain();

        osc.type = 'sine';
        osc.frequency.setValueAtTime(freqs[i], start);

        gain.gain.setValueAtTime(0.0001, start);
        gain.gain.linearRampToValueAtTime(0.095, start + 0.015);
        gain.gain.exponentialRampToValueAtTime(0.0001, start + 0.24);

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.start(start);
        osc.stop(start + 0.25);
      }
    } catch (_) {
      // Safe no-op.
    }
  }

  /// Calm descending tone confirming immediate emergency stop.
  void playAbortTone() {
    final ctx = _ensureContext();
    if (ctx == null) return;

    const freqs = <double>[392.0, 261.63];
    try {
      final baseTime = ctx.currentTime;
      for (var i = 0; i < freqs.length; i++) {
        final start = baseTime + (i * 0.13);
        final osc = ctx.createOscillator();
        final gain = ctx.createGain();

        osc.type = 'sine';
        osc.frequency.setValueAtTime(freqs[i], start);

        gain.gain.setValueAtTime(0.0001, start);
        gain.gain.linearRampToValueAtTime(0.10, start + 0.02);
        gain.gain.exponentialRampToValueAtTime(0.0001, start + 0.28);

        osc.connect(gain);
        gain.connect(ctx.destination);

        osc.start(start);
        osc.stop(start + 0.30);
      }
    } catch (_) {
      // Safe no-op.
    }
  }

  void dispose() {
    try {
      _ctx?.close();
    } catch (_) {
      // Ignore browser AudioContext close errors.
    }
    _ctx = null;
  }
}
