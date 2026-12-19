/// Adaptive 1-Euro Low-Pass Filter (Casiez et al., CHI 2012).
///
/// Suppresses high-frequency pose landmark jitter during isometric holds
/// (`ISO_HOLD`) while preserving `<50 ms` responsiveness for `Fast Drop`
/// velocity detection.
///
/// Pure Dart only (`dart:math`). Zero Flutter UI dependencies.
library;

import 'dart:math' as math;

/// Stateful scalar 1-Euro adaptive low-pass filter.
class OneEuroFilter {
  OneEuroFilter({
    this.minCutoff = 1.0,
    this.beta = 0.007,
    this.dCutoff = 1.0,
  });

  /// Minimum cutoff frequency in Hz (lower = smoother holds).
  final double minCutoff;

  /// Speed coefficient (higher = lower lag during rapid movements).
  final double beta;

  /// Derivative cutoff frequency in Hz.
  final double dCutoff;

  double? _prevValue;
  double? _prevDerivative;
  double? _prevTimestampSec;

  double _alpha(double cutoff, double dt) {
    final tau = 1.0 / (2.0 * math.pi * cutoff);
    return 1.0 / (1.0 + tau / dt);
  }

  /// Filters [value] sampled at [timestampSec] (monotonically increasing seconds).
  double filter(double value, double timestampSec) {
    if (_prevTimestampSec == null || _prevValue == null) {
      _prevValue = value;
      _prevDerivative = 0.0;
      _prevTimestampSec = timestampSec;
      return value;
    }

    final dt = timestampSec - _prevTimestampSec!;
    if (dt <= 1e-6) {
      return _prevValue!;
    }

    // 1. Filtered signal derivative (angular speed).
    final rawDerivative = (value - _prevValue!) / dt;
    final alphaD = _alpha(dCutoff, dt);
    final smoothedDerivative =
        alphaD * rawDerivative + (1.0 - alphaD) * (_prevDerivative ?? 0.0);

    // 2. Adaptive cutoff scales smoothly with velocity.
    final cutoff = minCutoff + beta * smoothedDerivative.abs();
    final alpha = _alpha(cutoff, dt);

    // 3. Low-pass filtered output.
    final filtered = alpha * value + (1.0 - alpha) * _prevValue!;

    _prevValue = filtered;
    _prevDerivative = smoothedDerivative;
    _prevTimestampSec = timestampSec;
    return filtered;
  }

  /// Resets internal filter state (required on protocol start, abort, or >1.5s occlusion).
  void reset() {
    _prevValue = null;
    _prevDerivative = null;
    _prevTimestampSec = null;
  }
}
