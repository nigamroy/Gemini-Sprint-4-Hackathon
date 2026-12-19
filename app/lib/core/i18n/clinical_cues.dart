import '../models/protocol_models.dart';

/// Locked 5-language clinical voice cue matrix and elder-friendly UI copy
/// verbatim from docs/SPEC_LOCK.md.
class ClinicalCues {
  ClinicalCues._();

  static const List<String> emergencyAbortKeywords = [
    'stop',
    'halt',
    'pause',
    'रुको',
    'ruko',
    'बंद',
    'நிறுத்து',
    'ఆపండి',
    'ನಿಲ್ಲಿಸಿ',
  ];

  static bool matchesAbortKeyword(String spokenText) {
    final normalized = spokenText.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return emergencyAbortKeywords.any((kw) => normalized.contains(kw.toLowerCase()));
  }

  static const Map<String, Map<String, String>> _voiceMatrix = {
    'CALIBRATED_READY': {
      'en': 'Full body framed. You may begin.',
      'hi': 'पूरा शरीर दिख रहा है — अब शुरू करें।',
      'ta': 'உடல் முழுவதும் தெரிகிறது — தொடங்குங்கள்.',
      'te': 'శరీరం పూర్తిగా కనిపిస్తోంది — ప్రారంభించండి.',
      'kn': 'ಸಂಪೂರ್ಣ ದೇಹ ಕಾಣುತ್ತಿದೆ — ಪ್ರಾರಂಭಿಸಿ.',
    },
    'PAIN_ROM_LIMIT': {
      'en': 'Stop depth here — stay within your safe range.',
      'hi': 'यहीं रुकें — सुरक्षित सीमा से आगे न झुकें।',
      'ta': 'இங்கேயே நிறுத்துங்கள் — பாதுகாப்பான வரம்பில் இருங்கள்.',
      'te': 'ఇక్కడే ఆపండి — సురక్షిత పరిధిలోనే ఉండండి.',
      'kn': 'ಇಲ್ಲೇ ನಿಲ್ಲಿಸಿ — ಸುರಕ್ಷಿತ ಮಿತಿಯಲ್ಲಿರಿ.',
    },
    'KNEE_VALGUS_LEFT': {
      'en': 'Left knee caving inward — align knee over toes.',
      'hi': 'बायाँ घुटना अंदर जा रहा है — घुटने को पंजों की सीध में बाहर रखें।',
      'ta': 'இடது முழங்கால் உள்ளே சாய்கிறது — கால் விரல்களுக்கு நேராக வைக்கவும்.',
      'te': 'ఎడమ మోకాలు లోపలికి వంగుతోంది — కాలి వేళ్లకు నేరుగా ఉంచండి.',
      'kn': 'ಎಡ ಮೊಣಕಾಲು ಒಳಗೆ ಬಾಗುತ್ತಿದೆ — ಕಾಲ್ಬೆರಳುಗಳ ನೇರಕ್ಕೆ ಇಡಿ.',
    },
    'KNEE_VALGUS_RIGHT': {
      'en': 'Right knee caving inward — align knee over toes.',
      'hi': 'दायाँ घुटना अंदर जा रहा है — घुटने को पंजों की सीध में बाहर रखें।',
      'ta': 'வலது முழங்கால் உள்ளே சாய்கிறது — கால் விரல்களுக்கு நேராக வைக்கவும்.',
      'te': 'కుడి మోకాలు లోపలికి వంగుతోంది — కాలి వేళ్లకు నేరుగా ఉంచండి.',
      'kn': 'ಬಲ ಮೊಣಕಾಲು ಒಳಗೆ ಬಾಗುತ್ತಿದೆ — ಕಾಲ್ಬೆರಳುಗಳ ನೇರಕ್ಕೆ ಇಡಿ.',
    },
    'TRAP_SHRUG': {
      'en': 'Relax your shoulder down away from your ear.',
      'hi': 'कंधा ढीला छोड़ें — कान से नीचे रखें।',
      'ta': 'தோள்பட்டையைத் தளர்த்தி கீழே இறக்கவும்.',
      'te': 'భుజాన్ని వదులుగా ఉంచి కిందకు దించండి.',
      'kn': 'ಭುಜವನ್ನು ಸಡಿಲಗೊಳಿಸಿ ಕೆಳಗೆ ಇಡಿ.',
    },
    'TRUNK_LEAN': {
      'en': 'Keep your chest upright and back straight.',
      'hi': 'सीना सीधा रखें — आगे या बगल में न झुकें।',
      'ta': 'மார்பை நிமிர்த்தி முதுகை நேராக வைக்கவும்.',
      'te': 'ఛాతీని నిటారుగా ఉంచి వీపును నేరుగా ఉంచండి.',
      'kn': 'ಎದೆಯನ್ನು ನೇರವಾಗಿಟ್ಟು ಬೆನ್ನು ನೆಟ್ಟಗಿಡಿ.',
    },
    'LUMBAR_ARCH': {
      'en': 'Avoid over-arching your lower back.',
      'hi': 'कमर को ज़्यादा ऊपर न मोड़ें।',
      'ta': 'கீழ் முதுகை அதிகமாக வளைக்க வேண்டாம்.',
      'te': 'నడుమును ఎక్కువగా వంచకండి.',
      'kn': 'ಸೊಂಟವನ್ನು ಅತಿಯಾಗಿ ಬಾಗಿಸಬೇಡಿ.',
    },
    'FAST_DROP': {
      'en': 'Slow down smoothly — control the movement.',
      'hi': 'धीरे नीचे जाएँ — गति पर नियंत्रण रखें।',
      'ta': 'மெதுவாக இறங்குங்கள் — இயக்கத்தைக் கட்டுப்படுத்தவும்.',
      'te': 'నెమ్మదిగా కదలండి — వేగాన్ని నియంత్రించండి.',
      'kn': 'ನಿಧಾನವಾಗಿ ಮಾಡಿ — ಚಲನೆಯನ್ನು ನಿಯಂತ್ರಿಸಿ.',
    },
    'GOOD_REP_RISE': {
      'en': 'Very good — rise slowly.',
      'hi': 'बहुत बढ़िया — धीरे ऊपर आएँ।',
      'ta': 'மிக நன்று — மெதுவாக எழுங்கள்.',
      'te': 'చాలా బాగుంది — నెమ్మదిగా పైకి లేవండి.',
      'kn': 'ತುಂಬಾ ಚೆನ್ನಾಗಿದೆ — ನಿಧಾನವಾಗಿ ಮೇಲೆ ಬನ್ನಿ.',
    },
    'OCCLUSION_PROMPT': {
      'en': 'Clothing is covering a joint — turn slightly sideways.',
      'hi': 'कपड़े से जोड़ ढक रहा है — थोड़ा तिरछा घूमें।',
      'ta': 'உடை மூட்டை மறைக்கிறது — சற்று பக்கவாட்டில் திரும்பவும்.',
      'te': 'బట్టలు కీలును కప్పివేశాయి — కొద్దిగా పక్కకు తిరగండి.',
      'kn': 'ಬಟ್ಟೆಯಿಂದ ಕೀಲು ಮರೆಯಾಗಿದೆ — ಸ್ವಲ್ಪ ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿ.',
    },
    'VOICE_ABORT_ACK': {
      'en': 'Exercise stopped safely. Take a breath and rest.',
      'hi': 'अभ्यास सुरक्षित रूप से रोक दिया गया है। आराम करें।',
      'ta': 'பயிற்சி பாதுகாப்பாக நிறுத்தப்பட்டது. ஓய்வெடுங்கள்.',
      'te': 'వ్యాయామం సురక్షితంగా ఆపబడింది. విశ్రాంతి తీసుకోండి.',
      'kn': 'ವ್ಯಾಯಾಮವನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ನಿಲ್ಲಿಸಲಾಗಿದೆ. ವಿಶ್ರಾಂತಿ ಪಡೆಯಿರಿ.',
    },
  };

  static String voiceCue(String cueKey, SupportedLanguage language) {
    final row = _voiceMatrix[cueKey];
    if (row == null) return '';
    return row[language.code] ?? row['en'] ?? '';
  }

  static List<String> get allCueKeys => _voiceMatrix.keys.toList(growable: false);

  static String greetingFor(SupportedLanguage language, String patientName) {
    final first = patientName.split(' ').first;
    final localizedFirst = first.toLowerCase() == 'sunita'
        ? switch (language) {
            SupportedLanguage.hi => 'सुनीता',
            SupportedLanguage.ta => 'சுனிதா',
            SupportedLanguage.te => 'సునీత',
            SupportedLanguage.kn => 'ಸುನೀತಾ',
            SupportedLanguage.en => 'Sunita',
          }
        : first;
    switch (language) {
      case SupportedLanguage.hi:
        return 'नमस्ते, $localizedFirst जी';
      case SupportedLanguage.ta:
        return 'வணக்கம், $localizedFirst';
      case SupportedLanguage.te:
        return 'నమస్కారం, $localizedFirst గారు';
      case SupportedLanguage.kn:
        return 'ನಮಸ್ಕಾರ, $localizedFirst ಅವರೇ';
      case SupportedLanguage.en:
        return 'Hi, $localizedFirst';
    }
  }

  static String startExerciseLabel(SupportedLanguage language) {
    switch (language) {
      case SupportedLanguage.hi:
        return 'अभ्यास शुरू करें';
      case SupportedLanguage.ta:
        return 'பயிற்சியைத் தொடங்கு';
      case SupportedLanguage.te:
        return 'వ్యాయామం ప్రారంభించు';
      case SupportedLanguage.kn:
        return 'ವ್ಯಾಯಾಮ ಪ್ರಾರಂಭಿಸಿ';
      case SupportedLanguage.en:
        return 'Start guided session';
    }
  }

  static String emergencyStopLabel(SupportedLanguage language) {
    switch (language) {
      case SupportedLanguage.hi:
        return 'रुकें (STOP)';
      case SupportedLanguage.ta:
        return 'நிறுத்து (STOP)';
      case SupportedLanguage.te:
        return 'ఆపండి (STOP)';
      case SupportedLanguage.kn:
        return 'ನಿಲ್ಲಿಸಿ (STOP)';
      case SupportedLanguage.en:
        return 'STOP NOW';
    }
  }

  static String assistantWelcome(SupportedLanguage language) {
    switch (language) {
      case SupportedLanguage.hi:
        return 'नमस्ते! मैं मीरा हूँ, आपकी PhysioMirror सहायक। फ़ोन सेटअप, ढीले कपड़ों, सुरक्षित सीमा (Safe ROM), या डॉक्टर को व्हाट्सएप रिपोर्ट भेजने के बारे में कुछ भी पूछें।';
      case SupportedLanguage.ta:
        return 'வணக்கம்! நான் மீரா, உங்கள் PhysioMirror உதவியாளர். போன் அமைப்பு, பயிற்சி வழிகாட்டுதல் அல்லது வாட்ஸ்அப் டாக்டர் கார்டு பற்றி எதையும் கேளுங்கள்.';
      case SupportedLanguage.te:
        return 'నమస్కారం! నేను మీరా, మీ PhysioMirror సహాయకురాలిని. ఫోన్ సెటప్, వ్యాయామ పద్ధతి లేదా వాట్సాప్ డాక్టర్ కార్డ్ గురించి ఏదైనా అడగండి.';
      case SupportedLanguage.kn:
        return 'ನಮಸ್ಕಾರ! ನಾನು ಮೀರಾ, ನಿಮ್ಮ PhysioMirror ಸಹಾಯಕಿ. ಫೋನ್ ಸೆಟಪ್, ವ್ಯಾಯಾಮ ಮಾರ್ಗದರ್ಶನ ಅಥವಾ ವಾಟ್ಸಾಪ್ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ಬಗ್ಗೆ ಏನಾದರೂ ಕೇಳಿ.';
      case SupportedLanguage.en:
        return 'Namaste! I am Mira, your PhysioMirror care guide. Ask me how to prop your phone on the floor, adjust for loose clothing, perform your prescribed exercises, or share your 12 KB Doctor Card on WhatsApp.';
    }
  }

  static List<String> quickAssistantPrompts(SupportedLanguage language) {
    switch (language) {
      case SupportedLanguage.hi:
        return const [
          'फ़ोन को ज़मीन पर कैसे रखें?',
          'कुर्ता-सलवार में ट्रैकिंग कैसे करें?',
          'दर्द हो तो तुरंत कैसे रोकें?',
          'डॉक्टर को व्हाट्सएप रिपोर्ट कैसे भेजें?',
        ];
      case SupportedLanguage.ta:
        return const [
          'போனை தரையில் எப்படி வைப்பது?',
          'தளர்வான உடை அணிந்தால் என்ன செய்வது?',
          'வலி வந்தால் உடனே நிறுத்துவது எப்படி?',
          'வாட்ஸ்அப்பில் டாக்டர் அறிக்கை அனுப்புவது எப்படி?',
        ];
      case SupportedLanguage.te:
        return const [
          'ఫోన్‌ను నేలపై ఎలా పెట్టాలి?',
          'వదులైన బట్టలతో ట్రాకింగ్ ఎలా చేయాలి?',
          'నొప్పి వస్తే వెంటనే ఎలా ఆపాలి?',
          'వాట్సాప్‌లో డాక్టర్ కార్డ్ ఎలా పంపాలి?',
        ];
      case SupportedLanguage.kn:
        return const [
          'ಫೋನ್ ಅನ್ನು ನೆಲದ ಮೇಲೆ ಹೇಗೆ ಇಡಬೇಕು?',
          'ಸಡಿಲ ಬಟ್ಟೆಯಲ್ಲಿ ಟ್ರ್ಯಾಕಿಂಗ್ ಹೇಗೆ?',
          'ನೋವು ಬಂದರೆ ತಕ್ಷಣ ನಿಲ್ಲಿಸುವುದು ಹೇಗೆ?',
          'ವಾಟ್ಸಾಪ್‌ನಲ್ಲಿ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ಹೇಗೆ ಕಳುಹಿಸಬೇಕು?',
        ];
      case SupportedLanguage.en:
        return const [
          'How do I prop my phone on the floor?',
          'Why did it pause for loose clothes?',
          'What if I feel pain during a rep?',
          'Is my bedroom video saved anywhere?',
        ];
    }
  }
}
