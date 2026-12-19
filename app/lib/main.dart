import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/models/protocol_models.dart';
import 'core/providers/app_providers.dart';
import 'core/theme/physio_theme.dart';
import 'core/widgets/responsive_shell.dart';
import 'features/assistant/assistant_chat_screen.dart';
import 'features/calibration/floor_calibration_screen.dart';
import 'features/clinician/physician_dashboard_screen.dart';
import 'features/home/patient_home_screen.dart';
import 'features/session/live_session_screen.dart';
import 'features/splash/physio_splash_screen.dart';
import 'features/summary/doctor_card_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PhysioMirrorApp()));
}

class PhysioMirrorApp extends StatelessWidget {
  const PhysioMirrorApp({super.key, this.showSplash = true});

  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PhysioMirror — Offline Home Physiotherapy Coach',
      debugShowCheckedModeBanner: false,
      theme: PhysioTheme.lightTheme(),
      home: _PhysioMirrorRoot(showSplash: showSplash),
    );
  }
}

enum _FullScreenFlow { none, liveSession, doctorCard }

class _PhysioMirrorRoot extends ConsumerStatefulWidget {
  const _PhysioMirrorRoot({required this.showSplash});

  final bool showSplash;

  @override
  ConsumerState<_PhysioMirrorRoot> createState() => _PhysioMirrorRootState();
}

class _PhysioMirrorRootState extends ConsumerState<_PhysioMirrorRoot> {
  late bool _showingSplash = widget.showSplash;
  int _tabIndex = 0;
  _FullScreenFlow _flow = _FullScreenFlow.none;
  SessionTelemetrySummary? _pendingSummary;

  void _startProtocolFlow(String protocolId) {
    ref.read(activeProtocolIdProvider.notifier).state = protocolId;
    setState(() {
      _flow = _FullScreenFlow.none;
      _tabIndex = 1;
    });
  }

  void _beginLiveSession() {
    setState(() {
      _flow = _FullScreenFlow.liveSession;
    });
  }

  void _openDoctorCard({SessionTelemetrySummary? summary}) {
    if (summary != null) {
      ref.read(latestSessionSummaryProvider.notifier).state = summary;
    }
    setState(() {
      _pendingSummary = summary;
      _flow = _FullScreenFlow.doctorCard;
    });
  }

  void _returnHome() {
    setState(() {
      _flow = _FullScreenFlow.none;
      _tabIndex = 0;
    });
  }

  void _openClinicianView() {
    setState(() {
      _flow = _FullScreenFlow.none;
      _tabIndex = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeProtocolId = ref.watch(activeProtocolIdProvider);

    Widget content;
    if (_showingSplash) {
      content = PhysioSplashScreen(
        key: const ValueKey('physio_splash'),
        onFinished: () {
          if (!mounted) return;
          setState(() => _showingSplash = false);
        },
      );
    } else if (_flow == _FullScreenFlow.liveSession) {
      content = LiveSessionScreen(
        key: const ValueKey('live_session'),
        protocolId: activeProtocolId,
        onCompleteSession: (summary) => _openDoctorCard(summary: summary),
        onExit: () {
          setState(() {
            _flow = _FullScreenFlow.none;
            _tabIndex = 1;
          });
        },
      );
    } else if (_flow == _FullScreenFlow.doctorCard) {
      content = DoctorCardScreen(
        key: const ValueKey('doctor_card'),
        sessionSummary: _pendingSummary,
        onReturnHome: _returnHome,
        onOpenClinician: _openClinicianView,
      );
    } else {
      final Widget body = switch (_tabIndex) {
        0 => PatientHomeScreen(
            onStartProtocol: _startProtocolFlow,
            onOpenDoctorCard: () => _openDoctorCard(),
            onOpenAssistant: () => setState(() => _tabIndex = 2),
          ),
        1 => FloorCalibrationScreen(
            protocolId: activeProtocolId,
            onBeginLiveSession: _beginLiveSession,
            onBack: _returnHome,
          ),
        2 => const AssistantChatScreen(),
        _ => const PhysicianDashboardScreen(),
      };

      content = ResponsiveShell(
        key: const ValueKey('main_shell'),
        currentIndex: _tabIndex,
        onSelectTab: (index) => setState(() => _tabIndex = index),
        child: body,
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: content,
    );
  }
}
