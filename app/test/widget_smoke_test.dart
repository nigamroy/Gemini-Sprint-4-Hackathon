import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:physiomirror/audio/voice_cue_cadence.dart';
import 'package:physiomirror/audio/web_speech_stub.dart';
import 'package:physiomirror/biomechanics/clinical_fsm.dart';
import 'package:physiomirror/core/models/protocol_models.dart';
import 'package:physiomirror/core/widgets/animated_mira_coach.dart';
import 'package:physiomirror/core/widgets/language_pill_bar.dart';
import 'package:physiomirror/features/session/guided_demo_stage.dart';
import 'package:physiomirror/features/splash/physio_splash_screen.dart';
import 'package:physiomirror/main.dart';

Future<void> _verifyFullAppFlows(WidgetTester tester, Size viewportSize) async {
  final isMobile = viewportSize.width < 840;
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    const ProviderScope(child: PhysioMirrorApp(showSplash: false)),
  );
  await tester.pump(const Duration(milliseconds: 350));

  // 1. Top App Bar shows generic profile ("Hi, User") + Standing Hip Abduction default
  expect(find.text('Hi, User'), findsWidgets);
  expect(find.textContaining('Ramesh'), findsNothing);
  expect(find.textContaining('Sunita'), findsNothing);
  expect(find.text('Standing Hip Abduction'), findsWidgets);
  expect(find.byType(AnimatedMiraCoach), findsWidgets);

  if (isMobile) {
    // Bottom nav uses clean neutral "Chat" without mentioning "Mira AI"
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Ask Mira AI'), findsNothing);
  }

  // Category filter check
  final shoulderFilter = find.text('Shoulder & Back').first;
  await tester.ensureVisible(shoulderFilter);
  await tester.tap(shoulderFilter);
  await tester.pump(const Duration(milliseconds: 200));
  expect(find.text('Shoulder Lift'), findsWidgets);
  expect(find.text('Glute Bridge'), findsWidgets);

  final allFilter = find.text('All 6').first;
  await tester.ensureVisible(allFilter);
  await tester.tap(allFilter);
  await tester.pump(const Duration(milliseconds: 200));

  // Language Dropdown Menu -> Hindi
  await tester.tap(find.byType(LanguagePillBar).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('हिन्दी').last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.text('नमस्ते, यूज़र'), findsWidgets);
  expect(find.text('अभ्यास शुरू करें'), findsWidgets);
  expect(find.textContaining('स्टैंडिंग हिप एबडक्शन'), findsWidgets);

  // Language Dropdown Menu -> Tamil -> back to English
  await tester.tap(find.byType(LanguagePillBar).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('தமிழ்').last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.text('வணக்கம், பயனர்'), findsWidgets);

  await tester.tap(find.byType(LanguagePillBar).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('English').last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));

  // 2. Streamlined 2-Step Floor Calibration
  await tester.tap(find.text(isMobile ? 'Setup' : 'Setup & Track').first);
  await tester.pump(const Duration(milliseconds: 350));
  expect(find.textContaining('Simulated IMU Tilt'), findsWidgets);
  expect(find.byType(AnimatedMiraCoach), findsWidgets);

  // 3. Live Patient Floor HUD -> Split Guided Demo Studio -> Emergency STOP -> Doctor Card
  final beginBtn = find.text('Begin Live Camera Tracking').first;
  await tester.ensureVisible(beginBtn);
  await tester.tap(beginBtn);
  await tester.pump(const Duration(milliseconds: 450));
  expect(find.textContaining('OFFLINE'), findsWidgets);
  expect(find.byType(GuidedDemoStage), findsOneWidget);
  expect(find.byType(AnimatedMiraCoach), findsWidgets);

  final stopBtn = find.text('STOP NOW').first;
  await tester.ensureVisible(stopBtn);
  await tester.tap(stopBtn);
  await tester.pump(const Duration(milliseconds: 300));

  final finishBtn = find.textContaining('Doctor Card').first;
  await tester.ensureVisible(finishBtn);
  await tester.tap(finishBtn);
  await tester.pump(const Duration(milliseconds: 350));

  // 4. 12 KB WhatsApp Doctor Card & Pain VAS Check-In
  expect(find.textContaining('WHATSAPP DOCTOR CARD'), findsWidgets);
  expect(find.textContaining('on WhatsApp'), findsWidgets);

  // 5. Physician Report & Safe ROM Ceiling Console
  final clinicianBtn = find.textContaining('Physician').first;
  await tester.ensureVisible(clinicianBtn);
  await tester.tap(clinicianBtn);
  await tester.pump(const Duration(milliseconds: 350));
  expect(find.textContaining('Safe ROM'), findsWidgets);

  // 6. Ask Mira AI Care Assistant Chatbot + Sharp Pain Red-Flag Escalation
  await tester.tap(find.text(isMobile ? 'Chat' : 'Ask Mira AI').first);
  await tester.pump(const Duration(milliseconds: 350));
  expect(find.textContaining('Ask Mira AI'), findsWidgets);

  final chatField = find.byType(TextField).first;
  await tester.enterText(chatField, 'I feel sharp pain in my knee');
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.textContaining('stop'), findsWidgets);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('NaturalWebSpeech smooths choppy separators into natural flowing phrases', () {
    final cleaned = NaturalWebSpeech.formatForNaturalSpeech(
      'Left knee caving inward — align knee over toes · breathe calmly',
    );
    expect(cleaned, 'Left knee caving inward, align knee over toes, breathe calmly');
  });

  test('VoiceCueCadenceController prevents repetitive occlusion & fault nagging while keeping Priority 1 instant', () {
    final cadence = VoiceCueCadenceController();
    const occludedSnap = BiomechanicsSnapshot(
      phase: FsmPhase.idle,
      primaryAngleDeg: 0,
      naive2dAngleDeg: 0,
      holdElapsedSec: 0,
      holdTargetSec: 2,
      cleanReps: 0,
      compensatedReps: 0,
      targetReps: 10,
      peakRomDeg: 0,
      valgusOrPrimaryDevDeg: 0,
      trunkLeanDeg: 0,
      lrAsymmetryDeg: 0,
      isOccluded: true,
      fullBodyFramed: false,
      activeCueKey: 'OCCLUSION_PROMPT',
    );

    // 0 ms & 400 ms: debounced (no premature nagging on transient flicker)
    expect(
      cadence.evaluate(snapshot: occludedSnap, nowMs: 1000, isCurrentlySpeaking: false).shouldSpeak,
      isFalse,
    );
    expect(
      cadence.evaluate(snapshot: occludedSnap, nowMs: 1400, isCurrentlySpeaking: false).shouldSpeak,
      isFalse,
    );

    // 650 ms: speaks ONCE calmly
    final first = cadence.evaluate(
      snapshot: occludedSnap,
      nowMs: 1650,
      isCurrentlySpeaking: false,
    );
    expect(first.shouldSpeak, isTrue);
    expect(first.cueKey, equals('OCCLUSION_PROMPT'));

    // Continuous occlusion for 30+ seconds: NEVER repeats!
    for (int t = 3000; t <= 35000; t += 2000) {
      final d = cadence.evaluate(
        snapshot: occludedSnap,
        nowMs: t,
        isCurrentlySpeaking: false,
      );
      expect(d.shouldSpeak, isFalse, reason: 'Occlusion must not nag repeatedly at t=$t');
    }

    // Priority 1 PAIN_ROM_LIMIT interrupts even while isCurrentlySpeaking == true
    const painSnap = BiomechanicsSnapshot(
      phase: FsmPhase.eccentric,
      primaryAngleDeg: 95,
      naive2dAngleDeg: 95,
      holdElapsedSec: 0,
      holdTargetSec: 2,
      cleanReps: 0,
      compensatedReps: 0,
      targetReps: 10,
      peakRomDeg: 95,
      valgusOrPrimaryDevDeg: 0,
      trunkLeanDeg: 0,
      lrAsymmetryDeg: 0,
      isOccluded: false,
      fullBodyFramed: true,
      activeFault: ClinicalFaultType.painRomLimit,
      activeCueKey: 'PAIN_ROM_LIMIT',
    );
    final urgent = cadence.evaluate(
      snapshot: painSnap,
      nowMs: 36000,
      isCurrentlySpeaking: true,
    );
    expect(urgent.shouldSpeak, isTrue);
    expect(urgent.urgent, isTrue);

    // Same non-urgent fault caps at 2 spoken reminders and respects 9s backoff
    const leanSnap = BiomechanicsSnapshot(
      phase: FsmPhase.eccentric,
      primaryAngleDeg: 32,
      naive2dAngleDeg: 32,
      holdElapsedSec: 0,
      holdTargetSec: 2,
      cleanReps: 0,
      compensatedReps: 0,
      targetReps: 10,
      peakRomDeg: 32,
      valgusOrPrimaryDevDeg: 0,
      trunkLeanDeg: 18,
      lrAsymmetryDeg: 0,
      isOccluded: false,
      fullBodyFramed: true,
      activeFault: ClinicalFaultType.posturalCompensation,
      activeCueKey: 'TRUNK_LEAN',
    );
    expect(
      cadence.evaluate(snapshot: leanSnap, nowMs: 40000, isCurrentlySpeaking: false).shouldSpeak,
      isTrue,
    );
    // 4 seconds later: still silent (9s backoff)
    expect(
      cadence.evaluate(snapshot: leanSnap, nowMs: 44000, isCurrentlySpeaking: false).shouldSpeak,
      isFalse,
    );
    // 10 seconds later: 1 gentle follow-up reminder
    expect(
      cadence.evaluate(snapshot: leanSnap, nowMs: 50000, isCurrentlySpeaking: false).shouldSpeak,
      isTrue,
    );
    // 10 seconds after that: capped at 2 reminders until cleared
    expect(
      cadence.evaluate(snapshot: leanSnap, nowMs: 60000, isCurrentlySpeaking: false).shouldSpeak,
      isFalse,
    );
  });

  testWidgets('Exercise-Motion Splash Screen animates smoothly and enters Home on Desktop & Mobile',
      (tester) async {
    for (final size in const [Size(1280, 800), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(key: ValueKey(size), child: const PhysioMirrorApp()),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(PhysioSplashScreen), findsOneWidget);
      expect(find.text('PhysioMirror'), findsOneWidget);
      expect(find.textContaining('3D ROM'), findsOneWidget);
      expect(find.byType(AnimatedMiraCoach), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap "Enter Studio" -> smoothly transitions into Home ("Hi, User")
      await tester.tap(find.text('Enter Studio'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PhysioSplashScreen), findsNothing);
      expect(find.text('Hi, User'), findsWidgets);
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('AnimatedMiraCoach renders and animates smoothly for all 6 protocols',
      (tester) async {
    for (final protocol in ExerciseProtocol.allProtocols) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: AnimatedMiraCoach(
                  protocol: protocol,
                  language: SupportedLanguage.hi,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 1600));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Desktop (1280x800): App Bar, Dropdown, User profile & all 6 screens pass',
      (tester) async {
    await _verifyFullAppFlows(tester, const Size(1280, 800));
  });

  testWidgets('Mobile (390x844): App Bar, Dropdown, clean bottom nav & all 6 screens pass',
      (tester) async {
    await _verifyFullAppFlows(tester, const Size(390, 844));
  });
}
