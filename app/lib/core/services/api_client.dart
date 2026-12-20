import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../i18n/clinical_cues.dart';
import '../models/protocol_models.dart';

/// Optional structured-JSON client for the PhysioMirror FastAPI backend.
/// Strictly NEVER transmits images or video — telemetry JSON (<= 12 KB) only.
/// Gracefully degrades to 100% offline deterministic responses if unreachable.
class PhysioApiClient {
  PhysioApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : baseUrl = baseUrl ?? resolveDefaultBaseUrl(),
        _client = httpClient ?? http.Client();

  /// Resolves API base URL automatically:
  /// - Honors explicit `--dart-define=API_BASE_URL=...` if provided.
  /// - On Flutter Web hosted on HTTPS/Cloud Run (or unified single-origin port),
  ///   uses relative same-origin paths (`''`) for zero-CORS, HTTPS-safe requests.
  /// - On local split dev (`127.0.0.1:8088` -> `127.0.0.1:8000`), points to `:8000`.
  static String resolveDefaultBaseUrl() {
    const envUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '__AUTO__');
    if (envUrl != '__AUTO__') {
      return envUrl.endsWith('/') ? envUrl.substring(0, envUrl.length - 1) : envUrl;
    }
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      final port = Uri.base.port;
      final isLocal = host == 'localhost' || host == '127.0.0.1';
      if (!isLocal || port == 8000 || port == 8080) {
        return '';
      }
    }
    return 'http://127.0.0.1:8000';
  }

  final String baseUrl;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 4);

  Future<bool> checkHealth() async {
    try {
      final res = await _client.get(Uri.parse('$baseUrl/health')).timeout(_timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<PatientProgressData> fetchPatientProgress(String patientId) async {
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/api/v1/patients/$patientId/progress'))
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return PatientProgressData.fromJson(decoded);
      }
    } catch (_) {
      // Offline-first fallback
    }
    return PatientProgressData.offlineDemoSeed();
  }

  Future<bool> uploadSessionSummary(SessionTelemetrySummary summary) async {
    try {
      final payload = jsonEncode(summary.toJson());
      // Hard privacy/size safeguard per Rule 02 (<= 12 KB)
      if (utf8.encode(payload).length > 12288) {
        return false;
      }
      final res = await _client
          .post(
            Uri.parse('$baseUrl/api/v1/sessions'),
            headers: const {'Content-Type': 'application/json'},
            body: payload,
          )
          .timeout(_timeout);
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<ClinicianPrescription?> updatePrescription(
    ClinicianPrescription prescription,
  ) async {
    try {
      final res = await _client
          .patch(
            Uri.parse(
              '$baseUrl/api/v1/patients/${prescription.patientId}/prescriptions/${prescription.protocolId}',
            ),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(prescription.toUpdateJson()),
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return ClinicianPrescription.fromJson(decoded);
      }
    } catch (_) {
      // Offline fallback returns local updated copy
    }
    return null;
  }

  Future<ClinicalSummaryData> fetchClinicalSummary({
    required String patientId,
    required SupportedLanguage language,
  }) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$baseUrl/api/v1/reports/summary'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'patient_id': patientId,
              'language_code': language.code,
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return ClinicalSummaryData.fromJson(decoded);
      }
    } catch (_) {
      // Fall through to deterministic offline template
    }
    return offlineSummaryFallback(patientId: patientId, language: language);
  }

  Future<String?> fetchDoctorCardSvg(String patientId) async {
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/api/v1/patients/$patientId/doctor-card.svg'))
          .timeout(_timeout);
      if (res.statusCode == 200) {
        return utf8.decode(res.bodyBytes);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<AssistantChatMessage> sendAssistantChat({
    required String patientId,
    required SupportedLanguage language,
    required String message,
    String? protocolId,
    List<AssistantChatMessage> history = const [],
  }) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$baseUrl/api/v1/assistant/chat'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'patient_id': patientId,
              'language_code': language.code,
              'protocol_id': protocolId,
              'message': message,
              'history': history
                  .take(6)
                  .map((m) => {'role': m.isUser ? 'user' : 'assistant', 'text': m.text})
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final prompts = (decoded['suggested_prompts'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();
        return AssistantChatMessage(
          id: 'bot_${DateTime.now().microsecondsSinceEpoch}',
          isUser: false,
          text: decoded['reply'] as String? ?? ClinicalCues.assistantWelcome(language),
          timestamp: DateTime.now(),
          safetyEscalated: decoded['safety_escalated'] as bool? ?? false,
          source: decoded['source'] as String? ?? 'backend',
          suggestedPrompts: prompts,
        );
      }
    } catch (_) {
      // Offline deterministic help engine
    }
    return offlineAssistantFallback(
      message: message,
      language: language,
      protocolId: protocolId,
    );
  }

  static ClinicalSummaryData offlineSummaryFallback({
    required String patientId,
    required SupportedLanguage language,
  }) {
    final encouragement = switch (language) {
      SupportedLanguage.hi =>
        'बहुत बढ़िया प्रगति! इस सप्ताह आपने 6 में से 7 दिन अभ्यास किया और आपका घुटना पहले से अधिक स्थिर है।',
      SupportedLanguage.ta =>
        'அருமையான முன்னேற்றம்! இந்த வாரம் 7 நாட்களில் 6 நாட்கள் பயிற்சி செய்துள்ளீர்கள்; முழங்கால் நிலைத்தன்மை மேம்பட்டுள்ளது.',
      SupportedLanguage.te =>
        'చాలా మంచి పురోగతి! ఈ వారం 7 రోజుల్లో 6 రోజులు వ్యాయామం చేశారు, మోకాలి స్థిరత్వం మెరుగుపడింది.',
      SupportedLanguage.kn =>
        'ತುಂಬಾ ಒಳ್ಳೆಯ ಪ್ರಗತಿ! ಈ ವಾರ 7 ದಿನಗಳಲ್ಲಿ 6 ದಿನ ಅಭ್ಯಾಸ ಮಾಡಿದ್ದೀರಿ, ಮೊಣಕಾಲಿನ ಸ್ಥಿರತೆ ಸುಧಾರಿಸಿದೆ.',
      SupportedLanguage.en =>
        'Wonderful consistency this week — 6 of 7 days completed with steadily improving knee flexion and calmer joint control.',
    };
    return ClinicalSummaryData(
      patientId: patientId,
      languageCode: language.code,
      source: 'deterministic-offline-fallback',
      patientEncouragement: encouragement,
      clinicianNote:
          'Post-ACL Week 4: 164 clean reps (22 compensated). Peak knee flexion 88.4° (+12.1° vs Wk 3); valgus rate reduced 28% -> 9%. L/R asymmetry 3.2°. Pain VAS improved 4/10 -> 2/10.',
      safetyDisclaimer:
          'Adherence & form guidance aid for clinician-prescribed physiotherapy. Not a diagnostic or medical prescription device.',
    );
  }

  static AssistantChatMessage offlineAssistantFallback({
    required String message,
    required SupportedLanguage language,
    String? protocolId,
  }) {
    final q = message.toLowerCase();
    final isPainRedFlag = [
      'sharp pain',
      'severe pain',
      'swelling',
      'numb',
      'dizzy',
      'chest',
      'bleed',
      'diagnos',
      'तेज दर्द',
      'सूजन',
      'चक्कर',
      'வலி',
      'నొప్పి',
      'ನೋವು',
    ].any(q.contains);

    if (isPainRedFlag) {
      final reply = switch (language) {
        SupportedLanguage.hi =>
          'कृपया तुरंत अभ्यास रोक दें ("रुको" बोलें या लाल STOP बटन दबाएँ)। तेज़ दर्द, सूजन या चक्कर आने पर अभ्यास जारी न रखें और अपने फ़िज़ियोथेरेपिस्ट या डॉक्टर से तुरंत संपर्क करें।',
        _ =>
          'Please stop the exercise right away (say "Stop" or tap STOP NOW). Never push through sharp pain, swelling, dizziness, or numbness — rest comfortably and contact your physiotherapist or physician before resuming.',
      };
      return AssistantChatMessage(
        id: 'bot_${DateTime.now().microsecondsSinceEpoch}',
        isUser: false,
        text: reply,
        timestamp: DateTime.now(),
        safetyEscalated: true,
        source: 'deterministic-offline-fallback',
        suggestedPrompts: ClinicalCues.quickAssistantPrompts(language),
      );
    }

    String reply;
    if (q.contains('floor') ||
        q.contains('prop') ||
        q.contains('wall') ||
        q.contains('bottle') ||
        q.contains('ज़मीन') ||
        q.contains('போன்') ||
        q.contains('ఫోన్') ||
        q.contains('ಫೋನ್')) {
      reply = switch (language) {
        SupportedLanguage.hi =>
          'अपने फ़ोन को दीवार या पानी की बोतल के सहारे ज़मीन पर थोड़ा पीछे झुकाकर रखें (0° से 20° तक)। फिर 5–6 फ़ीट पीछे खड़े हों — फ़ोन का गायरोस्कोप झुकाव को अपने आप ठीक कर लेता है।',
        _ =>
          'Lean your phone on the floor against a wall or water bottle (any angle from 0° to 20° works). Step back 5–6 feet until your full body is framed — our 6-axis IMU tilt lock automatically corrects the floor angle.',
      };
    } else if (q.contains('cloth') ||
        q.contains('kurta') ||
        q.contains('salwar') ||
        q.contains('saree') ||
        q.contains('pause') ||
        q.contains('कपड़') ||
        q.contains('कुर्ता') ||
        q.contains('உடை') ||
        q.contains('బట్ట') ||
        q.contains('ಬಟ್ಟೆ')) {
      reply = switch (language) {
        SupportedLanguage.hi =>
          'अगर ढीले कपड़ों (कुर्ता, सलवार या साड़ी) से घुटना या कूल्हा छिप जाता है, तो PhysioMirror गलत चेतावनी देने के बजाय रुक जाता है। कैमरे की ओर हल्का 30° तिरछा घूम जाएँ और अच्छी रोशनी रखें।',
        _ =>
          'When loose clothing like a kurta, salwar, or saree temporarily covers a joint (visibility below 65%), PhysioMirror pauses fault scoring instead of giving false errors. Simply turn slightly to a 30° diagonal angle toward the camera.',
      };
    } else if (q.contains('video') ||
        q.contains('privac') ||
        q.contains('save') ||
        q.contains('record') ||
        q.contains('upload')) {
      reply =
          'Zero video is ever recorded or uploaded. Every camera frame stays strictly in volatile RAM for under 16 milliseconds to extract 33 joint coordinates and is immediately discarded. Even your Doctor Card is only a tiny 12 KB numbers-only chart.';
    } else if (q.contains('whatsapp') ||
        q.contains('doctor') ||
        q.contains('report') ||
        q.contains('card') ||
        q.contains('डॉक्टर') ||
        q.contains('व्हाट्सएप')) {
      reply = switch (language) {
        SupportedLanguage.hi =>
          'सत्र पूरा होने के बाद अपना दर्द स्तर (0–10) चुनें और "WhatsApp पर डॉक्टर को भेजें" बटन दबाएँ। यह केवल 12 KB का साफ़ रिपोर्ट कार्ड भेजता है — कोई वीडियो नहीं।',
        _ =>
          'After finishing a session, select your comfort/Pain VAS rating (0–10) and tap "Share on WhatsApp". PhysioMirror creates a crisp 12 KB Doctor Card with your ROM trend, clean reps, and valgus progress — zero video attached.',
      };
    } else {
      final proto = protocolId != null ? ExerciseProtocol.byId(protocolId) : null;
      reply = proto != null
          ? 'For ${proto.displayName}: ${proto.patientSteps.join(' ')} Stay strictly within your clinician Safe ROM Ceiling and say "Stop" or "रुको" anytime to pause immediately.'
          : 'I can help you with floor phone setup (5–6 ft clearance), loose-clothing 30° diagonal framing, any of your 6 prescribed exercises, voice abort ("Stop" / "रुको"), or sending your 12 KB WhatsApp Doctor Card.';
    }

    return AssistantChatMessage(
      id: 'bot_${DateTime.now().microsecondsSinceEpoch}',
      isUser: false,
      text: reply,
      timestamp: DateTime.now(),
      safetyEscalated: false,
      source: 'deterministic-offline-fallback',
      suggestedPrompts: ClinicalCues.quickAssistantPrompts(language),
    );
  }
}
