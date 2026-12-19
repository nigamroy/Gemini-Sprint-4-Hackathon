import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/clinical_cues.dart';
import '../models/protocol_models.dart';
import '../services/api_client.dart';

/// Selected patient language (defaults to English, 1-tap toggle to HI/TA/TE/KN).
final languageProvider = StateProvider<SupportedLanguage>(
  (ref) => SupportedLanguage.en,
);

/// Currently active protocol chosen for calibration/exercise.
/// Defaults to Standing Hip Abduction as the featured home-screen exercise.
final activeProtocolIdProvider = StateProvider<String>(
  (ref) => 'standing_hip_abduction',
);

/// Calibrated floor tilt angle (pitch in degrees, 0°–20°) shared between
/// Floor Setup and the live Exercise HUD.
final calibratedImuPitchProvider = StateProvider<double>((ref) => 17.4);
final calibratedImuRollProvider = StateProvider<double>((ref) => 0.4);

/// Whether the user has enabled optional cloud sync (starts offline by default).
final backendReachableProvider = StateProvider<bool>((ref) => false);

/// Singleton API client.
final apiClientProvider = Provider<PhysioApiClient>((ref) {
  return PhysioApiClient();
});

/// Latest completed session summary awaiting Pain VAS check-in / WhatsApp share.
final latestSessionSummaryProvider = StateProvider<SessionTelemetrySummary?>(
  (ref) => null,
);

/// Patient progress & clinician prescriptions state (offline-first with live FastAPI sync).
class PatientProgressNotifier extends StateNotifier<PatientProgressData> {
  PatientProgressNotifier(this._api, this._ref)
      : super(PatientProgressData.offlineDemoSeed()) {
    refresh();
  }

  final PhysioApiClient _api;
  final Ref _ref;

  Future<void> refresh() async {
    final healthy = await _api.checkHealth();
    _ref.read(backendReachableProvider.notifier).state = healthy;
    if (healthy) {
      final fetched = await _api.fetchPatientProgress('pat_ramesh_01');
      state = fetched;
    }
  }

  Future<bool> recordCompletedSession(SessionTelemetrySummary summary) async {
    // Update local state immediately so offline mode always reflects new reps!
    final updatedRecent = [summary, ...state.recentSessions];
    final updatedClean = state.totalCleanReps + summary.cleanReps;
    final updatedComp = state.totalCompensatedReps + summary.compensatedReps;
    final updatedPeak =
        summary.peakRomDeg > state.peakFlexionDeg ? summary.peakRomDeg : state.peakFlexionDeg;
    final updatedFaults = Map<String, int>.from(state.faultBreakdown);
    summary.faultCounts.forEach((k, v) {
      updatedFaults[k] = (updatedFaults[k] ?? 0) + v;
    });

    final totalReps = updatedClean + updatedComp;
    final alignFaults = updatedFaults['PRIMARY_ALIGNMENT'] ?? 0;
    final updatedValgusPct =
        totalReps > 0 ? ((alignFaults / totalReps) * 100).round().clamp(0, 100) : state.valgusRatePercent;

    final updatedTrend = List<DailyRomPoint>.from(state.sevenDayTrend);
    if (updatedTrend.isNotEmpty) {
      final last = updatedTrend.last;
      updatedTrend[updatedTrend.length - 1] = DailyRomPoint(
        dayLabel: last.dayLabel,
        peakRomDeg: updatedPeak,
        cleanReps: last.cleanReps + summary.cleanReps,
        completed: true,
      );
    }

    state = PatientProgressData(
      patientId: state.patientId,
      patientName: state.patientName,
      patientAge: state.patientAge,
      clinicianName: state.clinicianName,
      rehabPhaseLabel: state.rehabPhaseLabel,
      adherenceDays: state.adherenceDays.clamp(1, state.adherenceTotalDays),
      adherenceTotalDays: state.adherenceTotalDays,
      totalCleanReps: updatedClean,
      totalCompensatedReps: updatedComp,
      peakFlexionDeg: updatedPeak,
      peakFlexionDeltaDeg: state.peakFlexionDeltaDeg,
      valgusRatePercent: updatedValgusPct,
      previousValgusRatePercent: state.previousValgusRatePercent,
      lrAsymmetryDeg: summary.lrAsymmetryDeg,
      painVasStart: state.painVasStart,
      painVasCurrent: summary.painVasAfter,
      sevenDayTrend: updatedTrend,
      faultBreakdown: updatedFaults,
      prescriptions: state.prescriptions,
      recentSessions: updatedRecent,
    );

    final uploaded = await _api.uploadSessionSummary(summary);
    _ref.read(backendReachableProvider.notifier).state = uploaded;
    if (uploaded) {
      final fresh = await _api.fetchPatientProgress(state.patientId);
      state = fresh;
    }
    return uploaded;
  }

  Future<bool> updatePrescription(ClinicianPrescription updated) async {
    final nextList = state.prescriptions
        .map((p) => p.protocolId == updated.protocolId ? updated : p)
        .toList();
    state = PatientProgressData(
      patientId: state.patientId,
      patientName: state.patientName,
      patientAge: state.patientAge,
      clinicianName: state.clinicianName,
      rehabPhaseLabel: state.rehabPhaseLabel,
      adherenceDays: state.adherenceDays,
      adherenceTotalDays: state.adherenceTotalDays,
      totalCleanReps: state.totalCleanReps,
      totalCompensatedReps: state.totalCompensatedReps,
      peakFlexionDeg: state.peakFlexionDeg,
      peakFlexionDeltaDeg: state.peakFlexionDeltaDeg,
      valgusRatePercent: state.valgusRatePercent,
      previousValgusRatePercent: state.previousValgusRatePercent,
      lrAsymmetryDeg: state.lrAsymmetryDeg,
      painVasStart: state.painVasStart,
      painVasCurrent: state.painVasCurrent,
      sevenDayTrend: state.sevenDayTrend,
      faultBreakdown: state.faultBreakdown,
      prescriptions: nextList,
      recentSessions: state.recentSessions,
    );

    final saved = await _api.updatePrescription(updated);
    if (saved != null) {
      _ref.read(backendReachableProvider.notifier).state = true;
      return true;
    }
    return false;
  }
}

final patientProgressProvider =
    StateNotifierProvider<PatientProgressNotifier, PatientProgressData>((ref) {
  return PatientProgressNotifier(ref.watch(apiClientProvider), ref);
});

/// Care Assistant Help Chatbot ("Mira") conversation state.
class AssistantChatNotifier extends StateNotifier<List<AssistantChatMessage>> {
  AssistantChatNotifier(this._api, this._ref)
      : super([
          AssistantChatMessage(
            id: 'welcome_0',
            isUser: false,
            text: ClinicalCues.assistantWelcome(SupportedLanguage.en),
            timestamp: DateTime.now(),
            suggestedPrompts:
                ClinicalCues.quickAssistantPrompts(SupportedLanguage.en),
          ),
        ]);

  final PhysioApiClient _api;
  final Ref _ref;
  bool isSending = false;

  void resetForLanguage(SupportedLanguage lang) {
    state = [
      AssistantChatMessage(
        id: 'welcome_${lang.code}_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        text: ClinicalCues.assistantWelcome(lang),
        timestamp: DateTime.now(),
        suggestedPrompts: ClinicalCues.quickAssistantPrompts(lang),
      ),
    ];
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final userMsg = AssistantChatMessage(
      id: 'usr_${DateTime.now().microsecondsSinceEpoch}',
      isUser: true,
      text: trimmed,
      timestamp: DateTime.now(),
    );
    state = [...state, userMsg];

    final lang = _ref.read(languageProvider);
    final activeProto = _ref.read(activeProtocolIdProvider);
    final reply = await _api.sendAssistantChat(
      patientId: 'pat_ramesh_01',
      language: lang,
      message: trimmed,
      protocolId: activeProto,
      history: state,
    );
    state = [...state, reply];
  }
}

final assistantChatProvider =
    StateNotifierProvider<AssistantChatNotifier, List<AssistantChatMessage>>(
        (ref) {
  return AssistantChatNotifier(ref.watch(apiClientProvider), ref);
});

/// Multilingual structured clinical summary provider (caches per language).
final clinicalSummaryProvider =
    FutureProvider.family<ClinicalSummaryData, SupportedLanguage>(
  (ref, language) async {
    final api = ref.watch(apiClientProvider);
    return api.fetchClinicalSummary(
      patientId: 'pat_ramesh_01',
      language: language,
    );
  },
);
