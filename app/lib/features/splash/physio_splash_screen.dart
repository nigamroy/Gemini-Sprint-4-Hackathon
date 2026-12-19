import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';
import '../../core/widgets/animated_mira_coach.dart';

/// Warm Clinical Atelier animated exercise-motion splash screen.
///
/// Features:
/// - 60 FPS articulated Coach Mira performing gentle Standing Hip Abduction
///   rehabilitation motion inside a breathing concentric kinematic ROM ring.
/// - Live tabular ROM sweep indicator (`0° -> 35° -> 0°`) synchronized with
///   the motion arc in Clinical Spruce (`#11644D`) on Warm Porcelain (`#FAF9F5`).
/// - Auto-advances smoothly after 2.6 s with an instant 1-tap Enter Studio button.
class PhysioSplashScreen extends ConsumerStatefulWidget {
  const PhysioSplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 2600),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  ConsumerState<PhysioSplashScreen> createState() => _PhysioSplashScreenState();
}

class _PhysioSplashScreenState extends ConsumerState<PhysioSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _arcController;
  late final AnimationController _progressController;
  late final AnimationController _entranceController;
  Timer? _autoFinishTimer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();

    _arcController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _progressController = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..forward();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _autoFinishTimer = Timer(widget.duration, _finishOnce);
  }

  void _finishOnce() {
    if (_completed || !mounted) return;
    _completed = true;
    _autoFinishTimer?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _autoFinishTimer?.cancel();
    _arcController.dispose();
    _progressController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final s = AppStrings.of(language);
    final featuredProtocol = ExerciseProtocol.byId('standing_hip_abduction');
    final fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    return Scaffold(
      backgroundColor: PhysioColors.paper,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finishOnce,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact =
                  constraints.maxWidth < 600 || constraints.maxHeight < 680;
              final medallionSize = isCompact ? 196.0 : 232.0;

              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: FadeTransition(
                    opacity: fadeAnim,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Concentric Exercise-Motion Medallion
                          AnimatedBuilder(
                            animation: _arcController,
                            builder: (context, child) {
                              final phase =
                                  (1.0 - math.cos(_arcController.value * 2 * math.pi)) *
                                      0.5;
                              final liveDeg = (phase * 35.0).round();

                              return SizedBox(
                                width: medallionSize + 40,
                                height: medallionSize + 48,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Breathing sage aura + kinematic ROM sweep arc
                                    CustomPaint(
                                      size: Size(
                                        medallionSize + 36,
                                        medallionSize + 36,
                                      ),
                                      painter: _KinematicSplashArcPainter(
                                        motionPhase: phase,
                                      ),
                                    ),
                                    // Articulated Coach Mira performing smooth exercise motion
                                    Container(
                                      width: medallionSize,
                                      height: medallionSize,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: PhysioColors.white,
                                        border: Border.all(
                                          color: PhysioColors.sageBorder,
                                          width: 1.5,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      padding: const EdgeInsets.all(14),
                                      child: child,
                                    ),
                                    // Live synchronized tabular ROM pill
                                    Positioned(
                                      bottom: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: PhysioColors.spruce,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: PhysioColors.paper,
                                            width: 2.5,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.accessibility_new_rounded,
                                              size: 14,
                                              color: PhysioColors.hudMint,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '3D ROM · ${liveDeg.toString().padLeft(2, '0')}°',
                                              style: PhysioTheme.telemetry(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: AnimatedMiraCoach(
                              protocol: featuredProtocol,
                              playing: true,
                              compact: true,
                              showPhasePill: false,
                              language: language,
                            ),
                          ),

                          SizedBox(height: isCompact ? 22 : 28),

                          // Editorial Wordmark & Brand Mark
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: PhysioColors.spruce,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.self_improvement_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Flexible(
                                child: Text(
                                  'PhysioMirror',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontSize: isCompact ? 30 : 34,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.9,
                                        color: PhysioColors.ink,
                                      ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          Text(
                            s.splashTagline,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  fontSize: isCompact ? 15.5 : 17,
                                  fontWeight: FontWeight.w500,
                                  color: PhysioColors.slate,
                                ),
                          ),

                          const SizedBox(height: 16),

                          // Calm On-Device Clinical Trust Pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: PhysioColors.sageWash,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: PhysioColors.sageBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                  color: PhysioColors.spruce,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    s.splashTrustLine,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PhysioTheme.telemetry(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: PhysioColors.spruceDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: isCompact ? 24 : 30),

                          // Smooth Auto-Progress Clinical Bar
                          SizedBox(
                            width: 190,
                            child: AnimatedBuilder(
                              animation: _progressController,
                              builder: (context, _) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: _progressController.value,
                                    minHeight: 4.5,
                                    backgroundColor: PhysioColors.stone,
                                    valueColor: const AlwaysStoppedAnimation(
                                      PhysioColors.spruce,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Instant 1-Tap Skip / Enter Studio
                          TextButton.icon(
                            onPressed: _finishOnce,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(140, 48),
                              foregroundColor: PhysioColors.spruce,
                            ),
                            icon: Text(
                              s.splashContinue,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            label: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Custom painter rendering a soft breathing sage halo and a crisp Clinical
/// Spruce kinematic angle arc synchronized with Coach Mira's rehabilitation motion.
class _KinematicSplashArcPainter extends CustomPainter {
  const _KinematicSplashArcPainter({required this.motionPhase});

  final double motionPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = math.min(size.width, size.height) / 2 - 4;

    // 1. Soft breathing sage-wash aura
    final auraRadius = outerRadius - 4 + (motionPhase * 7.0);
    canvas.drawCircle(
      center,
      auraRadius,
      Paint()
        ..color = PhysioColors.sageWash.withValues(alpha: 0.72)
        ..style = PaintingStyle.fill,
    );

    // 2. Hairline clinical calibration ring
    canvas.drawCircle(
      center,
      outerRadius - 2,
      Paint()
        ..color = PhysioColors.borderStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // 3. Synchronized Spruce ROM motion arc (sweeps gracefully along left/right)
    final arcRect = Rect.fromCircle(center: center, radius: outerRadius - 2);
    final sweepRad = (0.35 + motionPhase * 1.15) * math.pi;
    const startRad = -math.pi * 0.72;
    canvas.drawArc(
      arcRect,
      startRad,
      sweepRad,
      false,
      Paint()
        ..color = PhysioColors.spruce
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // 4. Moving kinematic tracking beacon dot at arc tip
    final tipAngle = startRad + sweepRad;
    final tipOffset = Offset(
      center.dx + (outerRadius - 2) * math.cos(tipAngle),
      center.dy + (outerRadius - 2) * math.sin(tipAngle),
    );
    canvas.drawCircle(
      tipOffset,
      6.0,
      Paint()..color = PhysioColors.paper,
    );
    canvas.drawCircle(
      tipOffset,
      4.2,
      Paint()..color = PhysioColors.spruce,
    );
  }

  @override
  bool shouldRepaint(covariant _KinematicSplashArcPainter oldDelegate) =>
      (oldDelegate.motionPhase - motionPhase).abs() > 0.002;
}
