import '../models/protocol_models.dart';

/// Complete 5-language (`EN`, `HI`, `TA`, `TE`, `KN`) localization system for
/// every screen, navigation tab, clinical protocol, animation rhythm pill,
/// Live HUD control, Mira Chatbot, 12 KB Doctor Card, and Physician Console.
class AppStrings {
  const AppStrings._(this.lang);

  final SupportedLanguage lang;

  static AppStrings of(SupportedLanguage lang) => AppStrings._(lang);

  String _pick({
    required String en,
    required String hi,
    required String ta,
    required String te,
    required String kn,
  }) {
    return switch (lang) {
      SupportedLanguage.en => en,
      SupportedLanguage.hi => hi,
      SupportedLanguage.ta => ta,
      SupportedLanguage.te => te,
      SupportedLanguage.kn => kn,
    };
  }

  // ---------------------------------------------------------------------------
  // NAVIGATION SHELL & BRAND
  // ---------------------------------------------------------------------------
  String get brandSubtitle => _pick(
        en: 'Home Rehab Coach',
        hi: 'घर पर फ़िज़ियो कोच',
        ta: 'வீட்டு பிசியோ வழிகாட்டி',
        te: 'ఇంటి ఫిజియో కోచ్',
        kn: 'ಮನೆಯ ಫಿಸಿಯೋ ಮಾರ್ಗದರ್ಶಿ',
      );

  String get offlineZeroVideoChip => _pick(
        en: '100% Offline · Zero Video',
        hi: '100% ऑफ़लाइन · कोई वीडियो नहीं',
        ta: '100% ஆஃப்லைன் · வீடியோ இல்லை',
        te: '100% ఆఫ్‌లైన్ · వీడియో లేదు',
        kn: '100% ಆಫ್‌ಲೈನ್ · ವೀಡಿಯೊ ಇಲ್ಲ',
      );

  String get offlineBadgeShort => _pick(
        en: 'OFFLINE · 0 B VIDEO',
        hi: 'ऑफ़लाइन · 0 B वीडियो',
        ta: 'ஆஃப்லைன் · 0 B வீடியோ',
        te: 'ఆఫ్‌లైన్ · 0 B వీడియో',
        kn: 'ಆಫ್‌ಲೈನ್ · 0 B ವೀಡಿಯೊ',
      );

  String get offlineZeroUploaded => _pick(
        en: 'OFFLINE · 0 B UPLOADED',
        hi: 'ऑफ़लाइन · 0 B अपलोड',
        ta: 'ஆஃப்லைன் · 0 B பதிவேற்றம்',
        te: 'ఆఫ్‌లైన్ · 0 B అప్‌లోడ్',
        kn: 'ಆಫ್‌ಲೈನ್ · 0 B ಅಪ್‌ಲೋಡ್',
      );

  String get voiceAndGuideLanguage => _pick(
        en: 'App & voice language',
        hi: 'ऐप और आवाज़ की भाषा',
        ta: 'செயலி & குரல் மொழி',
        te: 'యాప్ & వాయిస్ భాష',
        kn: 'ಆ್ಯಪ್ ಮತ್ತು ಧ್ವನಿ ಭಾಷೆ',
      );

  String get navToday => _pick(
        en: 'Today',
        hi: 'आज',
        ta: 'இன்று',
        te: 'ఈరోజు',
        kn: 'ಇಂದು',
      );

  String get navTodaySub => _pick(
        en: 'Prescribed plan',
        hi: 'निर्धारित योजना',
        ta: 'பரிந்துரைத்த திட்டம்',
        te: 'సూచించిన ప్రణాళిక',
        kn: 'ನಿಗದಿತ ಯೋಜನೆ',
      );

  String get navSetup => _pick(
        en: 'Setup & Track',
        hi: 'सेटअप और ट्रैक',
        ta: 'அமைப்பு & கண்காணிப்பு',
        te: 'సెటప్ & ట్రాక్',
        kn: 'ಸೆಟಪ್ ಮತ್ತು ಟ್ರ್ಯಾಕ್',
      );

  String get navSetupSub => _pick(
        en: 'Floor IMU & pose',
        hi: 'फ़्लोर IMU व पोज़',
        ta: 'தரை IMU & நிலை',
        te: 'ఫ్లోర్ IMU & పోజ్',
        kn: 'ನೆಲದ IMU ಮತ್ತು ಭಂಗಿ',
      );

  String get navAskMira => _pick(
        en: 'Ask Mira AI',
        hi: 'मीरा AI से पूछें',
        ta: 'மீரா AI-யிடம் கேளுங்கள்',
        te: 'మీరా AI ని అడగండి',
        kn: 'ಮೀರಾ AI ಕೇಳಿ',
      );

  String get navAskMiraSub => _pick(
        en: 'AI Care Assistant',
        hi: 'AI सहायक चैट',
        ta: 'AI உதவி உரையாடல்',
        te: 'AI సహాయ చాట్',
        kn: 'AI ಸಹಾಯಕ ಚಾಟ್',
      );

  /// Short neutral bottom-bar label (does not repeat "Mira AI" in bottom nav).
  String get navChatShort => _pick(
        en: 'Chat',
        hi: 'चैट',
        ta: 'உதவி',
        te: 'చాట్',
        kn: 'ಚಾಟ್',
      );

  String get navSetupShort => _pick(
        en: 'Setup',
        hi: 'सेटअप',
        ta: 'அமைப்பு',
        te: 'సెటప్',
        kn: 'ಸೆಟಪ್',
      );

  String get navDoctorShort => _pick(
        en: 'Doctor',
        hi: 'डॉक्टर',
        ta: 'மருத்துவர்',
        te: 'డాక్టర్',
        kn: 'ವೈದ್ಯರು',
      );

  String get navDoctor => _pick(
        en: 'Doctor View',
        hi: 'डॉक्टर रिपोर्ट',
        ta: 'மருத்துவர் பார்வை',
        te: 'డాక్టర్ నివేదిక',
        kn: 'ವೈದ್ಯರ ವರದಿ',
      );

  String get navDoctorSub => _pick(
        en: '12 KB card & ROM',
        hi: '12 KB कार्ड व ROM',
        ta: '12 KB கார்டு & ROM',
        te: '12 KB కార్డ్ & ROM',
        kn: '12 KB ಕಾರ್ಡ್ & ROM',
      );

  // ---------------------------------------------------------------------------
  // TODAY PLANNING SCREEN
  // ---------------------------------------------------------------------------
  String weeklyDaySubtitle(int done, int total, String phase, String doctor) {
    return switch (lang) {
      SupportedLanguage.hi =>
        'इस सप्ताह $done/$total दिन पूरे · $phase · $doctor के मार्गदर्शन में',
      SupportedLanguage.ta =>
        'இந்த வாரம் $done/$total நாட்கள் · $phase · $doctor வழிகாட்டுதலில்',
      SupportedLanguage.te =>
        'ఈ వారం $done/$total రోజులు · $phase · $doctor పర్యవేక్షణలో',
      SupportedLanguage.kn =>
        'ಈ ವಾರ $done/$total ದಿನಗಳು · $phase · $doctor ಮಾರ್ಗದರ್ಶನದಲ್ಲಿ',
      SupportedLanguage.en =>
        'Day $done of $total this week · $phase with $doctor',
    };
  }

  String get upNextInPlan => _pick(
        en: 'Up next in your plan',
        hi: 'आपका अगला अभ्यास',
        ta: 'உங்கள் அடுத்த பயிற்சி',
        te: 'మీ తదుపరి వ్యాయామం',
        kn: 'ನಿಮ್ಮ ಮುಂದಿನ ವ್ಯಾಯಾಮ',
      );

  String repsSetsLabel(int reps, int sets) => _pick(
        en: '$reps reps × $sets sets',
        hi: '$reps बार × $sets सेट',
        ta: '$reps முறை × $sets செட்',
        te: '$reps సార్లు × $sets సెట్లు',
        kn: '$reps ಬಾರಿ × $sets ಸೆಟ್',
      );

  String holdLabel(double sec) {
    final s = sec == sec.truncateToDouble()
        ? sec.toStringAsFixed(0)
        : sec.toStringAsFixed(1);
    return _pick(
      en: '${s}s hold',
      hi: '$s सेकंड रुकें',
      ta: '$s வினாடி நிறுத்து',
      te: '$s సెకన్లు ఆగండి',
      kn: '$s ಸೆಕೆಂಡ್ ಹಿಡಿಯಿರಿ',
    );
  }

  String safeLimitLabel(double deg) => _pick(
        en: 'Safe limit ${deg.toStringAsFixed(0)}°',
        hi: 'सुरक्षित सीमा ${deg.toStringAsFixed(0)}°',
        ta: 'பாதுகாப்பு வரம்பு ${deg.toStringAsFixed(0)}°',
        te: 'సురక్షిత పరిమితి ${deg.toStringAsFixed(0)}°',
        kn: 'ಸುರಕ್ಷಿತ ಮಿತಿ ${deg.toStringAsFixed(0)}°',
      );

  String fromClinician(String name) => _pick(
        en: 'From $name',
        hi: '$name का सुझाव',
        ta: '$name குறிப்பு',
        te: '$name సూచన',
        kn: '$name ಅವರ ಸೂಚನೆ',
      );

  String get clinicianDefaultNote => _pick(
        en: 'Keep movement smooth and stop immediately if sharp joint pain arises.',
        hi: 'हर गति को धीरे और नियंत्रित रखें; जोड़ में तेज़ दर्द होने पर तुरंत रुक जाएँ।',
        ta: 'இயக்கத்தை மெதுவாகவும் கட்டுப்பாட்டுடனும் செய்யவும்; கூர்மையான வலி வந்தால் உடனே நிறுத்துங்கள்.',
        te: 'కదలికను నెమ్మదిగా, నియంత్రణతో చేయండి; కీలులో తీవ్రమైన నొప్పి వస్తే వెంటనే ఆపండి.',
        kn: 'ಚಲನೆಯನ್ನು ನಿಧಾನವಾಗಿ ಮತ್ತು ನಿಯಂತ್ರಣದಿಂದ ಮಾಡಿ; ಕೀಲಿನಲ್ಲಿ ತೀವ್ರ ನೋವು ಬಂದರೆ ತಕ್ಷಣ ನಿಲ್ಲಿಸಿ.',
      );

  String get doctorCardButton => _pick(
        en: '12 KB Doctor Card',
        hi: '12 KB डॉक्टर कार्ड',
        ta: '12 KB டாக்டர் கார்டு',
        te: '12 KB డాక్టర్ కార్డ్',
        kn: '12 KB ಡಾಕ್ಟರ್ ಕಾರ್ಡ್',
      );

  String get prescribedRoutineTitle => _pick(
        en: 'Your prescribed routine',
        hi: 'आपके निर्धारित अभ्यास',
        ta: 'உங்கள் பரிந்துரைத்த பயிற்சிகள்',
        te: 'మీ సూచించిన వ్యాయామాలు',
        kn: 'ನಿಮ್ಮ ನಿಗದಿತ ವ್ಯಾಯಾಮಗಳು',
      );

  String get prescribedRoutineHint => _pick(
        en: 'Tap any exercise to watch Mira demonstrate, or press Start.',
        hi: 'मीरा का लाइव प्रदर्शन देखने के लिए किसी अभ्यास पर टैप करें, या शुरू करें।',
        ta: 'மீராவின் நேரடி செயல்முறையைப் பார்க்க பயிற்சியைத் தட்டவும் அல்லது தொடங்கவும்.',
        te: 'మీరా లైవ్ ప్రదర్శన చూడటానికి వ్యాయామంపై ట్యాప్ చేయండి లేదా ప్రారంభించండి.',
        kn: 'ಮೀರಾ ಅವರ ನೇರ ಪ್ರದರ್ಶನ ನೋಡಲು ಯಾವುದೇ ವ್ಯಾಯಾಮ ಟ್ಯಾಪ್ ಮಾಡಿ ಅಥವಾ ಪ್ರಾರಂಭಿಸಿ.',
      );

  String get filterAll => _pick(
        en: 'All 6',
        hi: 'सभी 6',
        ta: 'அனைத்து 6',
        te: 'అన్నీ 6',
        kn: 'ಎಲ್ಲಾ 6',
      );

  String get filterKneeLeg => _pick(
        en: 'Hip & Knee',
        hi: 'कूल्हा और घुटना',
        ta: 'இடுப்பு & முழங்கால்',
        te: 'తుంటి & మోకాలు',
        kn: 'ಸೊಂಟ ಮತ್ತು ಮೊಣಕಾಲು',
      );

  String get filterShoulderBack => _pick(
        en: 'Shoulder & Back',
        hi: 'कंधा और कमर',
        ta: 'தோள் & முதுகு',
        te: 'భుజం & వీపు',
        kn: 'ಭುಜ ಮತ್ತು ಬೆನ್ನು',
      );

  String get filterBalance => _pick(
        en: 'Balance',
        hi: 'संतुलन',
        ta: 'சமநிலை',
        te: 'సమతుల్యత',
        kn: 'ಸಮತೋಲನ',
      );

  String get weeklyRhythmTitle => _pick(
        en: 'Your weekly rhythm',
        hi: 'आपकी साप्ताहिक नियमितता',
        ta: 'உங்கள் வாராந்திர ஒழுங்கு',
        te: 'మీ వారపు క్రమశిక్షణ',
        kn: 'ನಿಮ್ಮ ವಾರದ ಅಭ್ಯಾಸ',
      );

  String daysFraction(int done, int total) => _pick(
        en: '$done/$total days',
        hi: '$done/$total दिन',
        ta: '$done/$total நாட்கள்',
        te: '$done/$total రోజులు',
        kn: '$done/$total ದಿನಗಳು',
      );

  String get doctorReportLink => _pick(
        en: 'Doctor report',
        hi: 'डॉक्टर रिपोर्ट',
        ta: 'மருத்துவர் அறிக்கை',
        te: 'డాక్టర్ నివేదిక',
        kn: 'ವೈದ್ಯರ ವರದಿ',
      );

  String get cleanRepsThisWeek => _pick(
        en: 'clean reps this week',
        hi: 'सही दोहराव (इस सप्ताह)',
        ta: 'சரியான பயிற்சிகள் (இந்த வாரம்)',
        te: 'సరైన రెప్స్ (ఈ వారం)',
        kn: 'ಸರಿಯಾದ ಅಭ್ಯಾಸಗಳು (ಈ ವಾರ)',
      );

  String peakBendLabel(double delta) => _pick(
        en: 'peak ROM (+${delta.toStringAsFixed(1)}°)',
        hi: 'अधिकतम मोड़ (+${delta.toStringAsFixed(1)}°)',
        ta: 'அதிகபட்ச வளைவு (+${delta.toStringAsFixed(1)}°)',
        te: 'గరిష్ట వంపు (+${delta.toStringAsFixed(1)}°)',
        kn: 'ಗರಿಷ್ಠ ಚಲನೆ (+${delta.toStringAsFixed(1)}°)',
      );

  String get painEasingLabel => _pick(
        en: 'pain level easing',
        hi: 'दर्द में सुधार',
        ta: 'வலி குறைந்து வருகிறது',
        te: 'నొప్పి తగ్గుతోంది',
        kn: 'ನೋವು ಕಡಿಮೆಯಾಗುತ್ತಿದೆ',
      );

  String get askMiraBannerTitle => _pick(
        en: 'Have a question? Ask Mira AI',
        hi: 'कोई सवाल है? मीरा AI से पूछें',
        ta: 'கேள்வி உள்ளதா? மீரா AI-யிடம் கேளுங்கள்',
        te: 'ఏదైనా సందేహమా? మీరా AI ని అడగండి',
        kn: 'ಪ್ರಶ್ನೆ ಇದೆಯೇ? ಮೀರಾ AI ಕೇಳಿ',
      );

  String get askMiraBannerSub => _pick(
        en: 'Floor setup, loose clothing tips, or WhatsApp report help in 5 languages.',
        hi: 'फ़ोन सेटअप, ढीले कपड़ों की सलाह, या व्हाट्सएप रिपोर्ट के लिए 5 भाषाओं में मदद।',
        ta: 'தரை அமைப்பு, தளர்வான உடை ஆலோசனை அல்லது வாட்ஸ்அப் அறிக்கை உதவி 5 மொழிகளில்.',
        te: 'ఫోన్ సెటప్, వదులైన బట్టల చిట్కాలు లేదా వాట్సాప్ నివేదిక సహాయం 5 భాషల్లో.',
        kn: 'ಫೋನ್ ಸೆಟಪ್, ಸಡಿಲ ಬಟ್ಟೆ ಸಲಹೆ ಅಥವಾ ವಾಟ್ಸಾಪ್ ವರದಿ ಸಹಾಯ 5 ಭಾಷೆಗಳಲ್ಲಿ.',
      );

  String get askShort => _pick(
        en: 'Ask',
        hi: 'पूछें',
        ta: 'கேள்',
        te: 'అడగండి',
        kn: 'ಕೇಳಿ',
      );

  String get medicalDisclaimer => _pick(
        en: 'Adherence & form guidance aid for clinician-prescribed physiotherapy. Not a diagnostic or medical prescription device.',
        hi: 'यह केवल डॉक्टर द्वारा बताए गए फ़िज़ियोथेरेपी अभ्यास में सही मुद्रा व नियमितता के लिए सहायक है — यह निदान या चिकित्सीय उपकरण नहीं है।',
        ta: 'மருத்துவர் பரிந்துரைத்த பிசியோதெரபி பயிற்சிக்கான வழிகாட்டி மட்டுமே. இது நோய் கண்டறியும் மருத்துவ கருவி அல்ல.',
        te: 'వైద్యులు సూచించిన ఫిజియోథెరపీ వ్యాయామాలకు మార్గదర్శి మాత్రమే. ఇది వ్యాధి నిర్ధారణ పరికరం కాదు.',
        kn: 'ವೈದ್ಯರು ಸೂಚಿಸಿದ ಫಿಸಿಯೋಥೆರಪಿ ಅಭ್ಯಾಸಕ್ಕೆ ಮಾರ್ಗದರ್ಶಿ ಮಾತ್ರ. ಇದು ರೋಗನಿರ್ಣಯ ಸಾಧನವಲ್ಲ.',
      );

  // ---------------------------------------------------------------------------
  // COACH MIRA STAGE & ANIMATION RHYTHM LABELS
  // ---------------------------------------------------------------------------
  String get miraLiveDemo => _pick(
        en: 'Coach Mira · Live Demo',
        hi: 'कोच मीरा · लाइव प्रदर्शन',
        ta: 'பயிற்சியாளர் மீரா · நேரடி செயல்முறை',
        te: 'కోచ్ మీరా · లైవ్ ప్రదర్శన',
        kn: 'ಕೋಚ್ ಮೀರಾ · ನೇರ ಪ್ರದರ್ಶನ',
      );

  String get miraFormPose => _pick(
        en: 'Coach Mira · Form Pose',
        hi: 'कोच मीरा · सही मुद्रा',
        ta: 'பயிற்சியாளர் மீரா · சரியான நிலை',
        te: 'కోచ్ మీరా · సరైన భంగిమ',
        kn: 'ಕೋಚ್ ಮೀರಾ · ಸರಿಯಾದ ಭಂಗಿ',
      );

  String get stillToggle => _pick(
        en: 'Still',
        hi: 'चित्र',
        ta: 'படம்',
        te: 'చిత్రం',
        kn: 'ಚಿತ್ರ',
      );

  String get animateToggle => _pick(
        en: 'Animate',
        hi: 'एनिमेशन',
        ta: 'இயக்கம்',
        te: 'యానిమేట్',
        kn: 'ಚಲನೆ',
      );

  String animationEccentricLabel(String protocolId) {
    return switch (protocolId) {
      'mini_box_squat' => _pick(
          en: 'Lower slowly',
          hi: 'धीरे नीचे जाएँ',
          ta: 'மெதுவாக இறங்குங்கள்',
          te: 'నెమ్మదిగా కిందకు వంగండి',
          kn: 'ನಿಧಾನವಾಗಿ ಕೆಳಗಿಳಿಯಿರಿ',
        ),
      'terminal_knee_extension' => _pick(
          en: 'Straighten knee',
          hi: 'घुटना सीधा करें',
          ta: 'முழங்காலை நேராக்குங்கள்',
          te: 'మోకాలిని నేరుగా చేయండి',
          kn: 'ಮೊಣಕಾಲು ನೇರಗೊಳಿಸಿ',
        ),
      'shoulder_abduction' => _pick(
          en: 'Raise arm gently',
          hi: 'हाथ धीरे ऊपर उठाएँ',
          ta: 'கையை மெதுவாக உயர்த்துங்கள்',
          te: 'చేతిని నెమ్మదిగా పైకెత్తండి',
          kn: 'ಕೈಯನ್ನು ನಿಧಾನವಾಗಿ ಎತ್ತಿರಿ',
        ),
      'glute_bridge' => _pick(
          en: 'Lift hips smoothly',
          hi: 'कमर धीरे ऊपर उठाएँ',
          ta: 'இடுப்பை மெதுவாக உயர்த்துங்கள்',
          te: 'తుంటిని నెమ్మదిగా పైకెత్తండి',
          kn: 'ಸೊಂಟವನ್ನು ನಿಧಾನವಾಗಿ ಎತ್ತಿರಿ',
        ),
      'standing_hip_abduction' => _pick(
          en: 'Lift leg to side',
          hi: 'पैर धीरे बगल में उठाएँ',
          ta: 'காலை பக்கவாட்டில் உயர்த்துங்கள்',
          te: 'కాలిని పక్కకు నెమ్మదిగా ఎత్తండి',
          kn: 'ಕಾಲನ್ನು ಪಕ್ಕಕ್ಕೆ ನಿಧಾನವಾಗಿ ಎತ್ತಿರಿ',
        ),
      'single_leg_stance' => _pick(
          en: 'Lift foot gently',
          hi: 'पैर हल्का ऊपर उठाएँ',
          ta: 'பாதத்தை மெதுவாக உயர்த்துங்கள்',
          te: 'పాదాన్ని మెల్లగా పైకెత్తండి',
          kn: 'ಪಾದವನ್ನು ಮೆಲ್ಲಗೆ ಎತ್ತಿರಿ',
        ),
      _ => _pick(
          en: 'Move smoothly',
          hi: 'धीरे हिलें',
          ta: 'மெதுவாக நகருங்கள்',
          te: 'నెమ్మదిగా కదలండి',
          kn: 'ನಿಧಾನವಾಗಿ ಚಲಿಸಿ',
        ),
    };
  }

  String animationHoldLabel(String holdText) => _pick(
        en: 'Hold steady · $holdText',
        hi: 'स्थिर रुकें · $holdText',
        ta: 'நிலையாக இருங்கள் · $holdText',
        te: 'స్థిరంగా ఆగండి · $holdText',
        kn: 'ಸ್ಥಿರವಾಗಿ ಹಿಡಿಯಿರಿ · $holdText',
      );

  String animationReturnLabel(String protocolId) {
    return switch (protocolId) {
      'mini_box_squat' => _pick(
          en: 'Rise smoothly',
          hi: 'धीरे ऊपर आएँ',
          ta: 'மெதுவாக எழுங்கள்',
          te: 'నెమ్మదిగా పైకి లేవండి',
          kn: 'ನಿಧಾನವಾಗಿ ಮೇಲೆದ್ದೇಳಿ',
        ),
      'single_leg_stance' => _pick(
          en: 'Place foot down',
          hi: 'पैर धीरे नीचे रखें',
          ta: 'பாதத்தை கீழே வையுங்கள்',
          te: 'పాదాన్ని కిందకు దించండి',
          kn: 'ಪಾದವನ್ನು ಕೆಳಗಿಡಿ',
        ),
      _ => _pick(
          en: 'Return slowly',
          hi: 'धीरे वापस लाएँ',
          ta: 'மெதுவாக திரும்புங்கள்',
          te: 'నెమ్మదిగా వెనక్కి రండి',
          kn: 'ನಿಧಾನವಾಗಿ ಹಿಂದಿರುಗಿ',
        ),
    };
  }

  String get animationBreatheReset => _pick(
        en: 'Breathe & reset',
        hi: 'साँस लें और तैयार हों',
        ta: 'மூச்சு விட்டு தயாராகுங்கள்',
        te: 'శ్వాస తీసుకుని సిద్ధం కండి',
        kn: 'ಉಸಿರಾಡಿ ಮತ್ತು ಸಿದ್ಧರಾಗಿ',
      );

  // ---------------------------------------------------------------------------
  // ALL 6 CLINICAL PROTOCOLS (NAME, SHORT NAME, INDICATION, GUARD, STEPS)
  // ---------------------------------------------------------------------------
  String protocolDisplayName(ExerciseProtocol p) {
    return switch (p.protocolId) {
      'standing_hip_abduction' => _pick(
          en: 'Standing Hip Abduction',
          hi: 'स्टैंडिंग हिप एबडक्शन (कूल्हा व्यायाम)',
          ta: 'நின்ற நிலை இடுப்புப் பயிற்சி',
          te: 'స్టాండింగ్ హిప్ అబ్డక్షన్ (తుంటి వ్యాయామం)',
          kn: 'ನಿಂತಿರುವ ಸೊಂಟದ ವ್ಯಾಯಾಮ',
        ),
      'mini_box_squat' => _pick(
          en: 'Mini / Box Squat (45–90°)',
          hi: 'मिनी / बॉक्स स्क्वाट (45–90°)',
          ta: 'மினி / பாக்ஸ் ஸ்குவாட் (45–90°)',
          te: 'మిని / బాక్స్ స్క్వాట్ (45–90°)',
          kn: 'ಮಿನಿ / ಬಾಕ್ಸ್ ಸ್ಕ್ವಾಟ್ (45–90°)',
        ),
      'terminal_knee_extension' => _pick(
          en: 'Terminal Knee Extension',
          hi: 'टर्मिनल नी एक्सटेंशन (घुटना सीधा करना)',
          ta: 'முழங்கால் நீட்டிப்பு பயிற்சி',
          te: 'టెర్మినల్ నీ ఎక్స్‌టెన్షన్ (మోకాలి సాగతీత)',
          kn: 'ಟರ್ಮಿನಲ್ ನೀ ಎಕ್ಸ್‌ಟೆನ್ಷನ್ (ಮೊಣಕಾಲು ನೇರ)',
        ),
      'shoulder_abduction' => _pick(
          en: 'Shoulder Abduction',
          hi: 'शोल्डर एबडक्शन (कंधा उठाना)',
          ta: 'தோள்பட்டை உயர்த்தும் பயிற்சி',
          te: 'షోల్డర్ అబ్డక్షన్ (భుజం ఎత్తే వ్యాయామం)',
          kn: 'ಭುಜ ಎತ್ತುವ ವ್ಯಾಯಾಮ',
        ),
      'glute_bridge' => _pick(
          en: 'Glute Bridge',
          hi: 'ग्लूट ब्रिज (कमर व कूल्हा सेतु)',
          ta: 'குளூட் பிரிட்ஜ் (முதுகுப் பயிற்சி)',
          te: 'గ్లూట్ బ్రిడ్జ్ (నడుము వ్యాయామం)',
          kn: 'ಗ್ಲೂಟ್ ಬ್ರಿಡ್ಜ್ (ಬೆನ್ನು-ಸೊಂಟ ವ್ಯಾಯಾಮ)',
        ),
      'single_leg_stance' => _pick(
          en: 'Single-Leg Stance',
          hi: 'सिंगल-लेग स्टांस (एक पैर संतुलन)',
          ta: 'ஒற்றைக் கால் சமநிலை பயிற்சி',
          te: 'సింగిల్-లెగ్ స్టాన్స్ (ఒంటి కాలి సమతుల్యత)',
          kn: 'ಒಂಟಿ ಕಾಲಿನ ಸಮತೋಲನ',
        ),
      _ => p.displayName,
    };
  }

  String protocolShortName(ExerciseProtocol p) {
    return switch (p.protocolId) {
      'standing_hip_abduction' => _pick(
          en: 'Hip Abduction',
          hi: 'हिप एबडक्शन',
          ta: 'இடுப்புப் பயிற்சி',
          te: 'హిప్ అబ్డక్షన్',
          kn: 'ಸೊಂಟದ ವ್ಯಾಯಾಮ',
        ),
      'mini_box_squat' => _pick(
          en: 'Mini Squat',
          hi: 'मिनी स्क्वाट',
          ta: 'மினி ஸ்குவாட்',
          te: 'మిని స్క్వాట్',
          kn: 'ಮಿನಿ ಸ್ಕ್ವಾಟ್',
        ),
      'terminal_knee_extension' => _pick(
          en: 'Knee Extension',
          hi: 'घुटना सीधा',
          ta: 'முழங்கால் நீட்டிப்பு',
          te: 'మోకాలి సాగతీత',
          kn: 'ಮೊಣಕಾಲು ನೇರ',
        ),
      'shoulder_abduction' => _pick(
          en: 'Shoulder Lift',
          hi: 'कंधा उठाना',
          ta: 'தோள்பட்டை உயர்வு',
          te: 'భుజం వ్యాయామం',
          kn: 'ಭುಜದ ವ್ಯಾಯಾಮ',
        ),
      'glute_bridge' => _pick(
          en: 'Glute Bridge',
          hi: 'ग्लूट ब्रिज',
          ta: 'குளூட் பிரிட்ஜ்',
          te: 'గ్లూట్ బ్రిడ్జ్',
          kn: 'ಗ್ಲೂಟ್ ಬ್ರಿಡ್ಜ್',
        ),
      'single_leg_stance' => _pick(
          en: 'Balance Hold',
          hi: 'संतुलन अभ्यास',
          ta: 'சமநிலை பயிற்சி',
          te: 'సమతుల్యత',
          kn: 'ಸಮತೋಲನ',
        ),
      _ => p.shortName,
    };
  }

  String protocolIndication(ExerciseProtocol p) {
    return switch (p.protocolId) {
      'standing_hip_abduction' => _pick(
          en: 'Hip Recovery · Lateral Torso Lean Guard',
          hi: 'कूल्हे की रिकवरी · शरीर झुकने से सुरक्षा',
          ta: 'இடுப்பு மீட்பு · உடல் சாய்வைத் தடுக்கும் பாதுகாப்பு',
          te: 'తుంటి రికవరీ · శరీరం పక్కకు వంగకుండా రక్షణ',
          kn: 'ಸೊಂಟದ ಚೇತರಿಕೆ · ದೇಹ ವಾಲದಂತೆ ರಕ್ಷಣೆ',
        ),
      'mini_box_squat' => _pick(
          en: 'Post-ACL & Knee OA · Valgus & Depth Guard',
          hi: 'ACL व घुटना रिहैब · घुटना अंदर जाने व गहराई की सुरक्षा',
          ta: 'ACL & முழங்கால் மீட்பு · வால்கஸ் & ஆழ பாதுகாப்பு',
          te: 'ACL & మోకాలి రిహాబ్ · వాల్గస్ & లోతు రక్షణ',
          kn: 'ACL ಮತ್ತು ಮೊಣಕಾಲು ಚೇತರಿಕೆ · ವಾಲ್ಗಸ್ ರಕ್ಷಣೆ',
        ),
      'terminal_knee_extension' => _pick(
          en: 'Total Knee Replacement · Lockout & Hold',
          hi: 'घुटना प्रत्यारोपण रिहैब · सीधा लॉक व होल्ड',
          ta: 'முழங்கால் மாற்று அறுவை சிகிச்சை · நேராக்கி நிறுத்துதல்',
          te: 'మోకాలి మార్పిడి రిహాబ్ · నేరుగా లాక్ & హోల్డ్',
          kn: 'ಮೊಣಕಾಲು ಬದಲಾವಣೆ ಚೇತರಿಕೆ · ನೇರ ಹಿಡಿತ',
        ),
      'shoulder_abduction' => _pick(
          en: 'Frozen Shoulder · Trap Shrug & Lean Guard',
          hi: 'फ़्रोज़न शोल्डर · कंधा उचकने व झुकने से सुरक्षा',
          ta: 'உறைந்த தோள்பட்டை · தோள் தூக்குதல் தடுப்பு',
          te: 'ఫ్రోజెన్ షోల్డర్ · భుజం ఎగరవేత & వంపు రక్షణ',
          kn: 'ಫ್ರೋಜನ್ ಶೋಲ್ಡರ್ · ಭುಜ ಏರುವಿಕೆ ತಡೆ',
        ),
      'glute_bridge' => _pick(
          en: 'Lower-Back Rehab · Lumbar Arch Guard',
          hi: 'कमर दर्द रिहैब · निचली कमर ज़्यादा मुड़ने से सुरक्षा',
          ta: 'கீழ் முதுகு மீட்பு · அதிக வளைவு தடுப்பு',
          te: 'నడుము రిహాబ్ · వెన్ను అధిక వంపు రక్షణ',
          kn: 'ಸೊಂಟದ ನೋವು ಚೇತರಿಕೆ · ಬೆನ್ನು ಬಾಗುವಿಕೆ ತಡೆ',
        ),
      'single_leg_stance' => _pick(
          en: 'Ankle Sprain & Elderly Fall Prevention',
          hi: 'टखने की मोच और बुज़ुर्गों में गिरने से बचाव',
          ta: 'கணுக்கால் சுளுக்கு & முதியோர் விழாமல் தடுத்தல்',
          te: 'చీలమండ బెణుకు & పెద్దలు పడిపోకుండా రక్షణ',
          kn: 'ಪಾದದ ಉಳುಕು ಮತ್ತು ಹಿರಿಯರ ಬೀಳುವಿಕೆ ತಡೆ',
        ),
      _ => p.indication,
    };
  }

  String protocolFaultLabel(ExerciseProtocol p) {
    return switch (p.protocolId) {
      'standing_hip_abduction' => _pick(
          en: 'Lateral Lean Guard',
          hi: 'बगल झुकाव सुरक्षा',
          ta: 'பக்கவாட்டு சாய்வு தடுப்பு',
          te: 'పక్కకు వంగే రక్షణ',
          kn: 'ಪಕ್ಕದ ವಾಲುವಿಕೆ ತಡೆ',
        ),
      'mini_box_squat' => _pick(
          en: 'Knee Valgus Guard',
          hi: 'घुटना मुड़ने से सुरक्षा',
          ta: 'முழங்கால் உள்சாய்வு தடுப்பு',
          te: 'మోకాలి వాల్గస్ రక్షణ',
          kn: 'ಮೊಣಕಾಲು ವಾಲ್ಗಸ್ ತಡೆ',
        ),
      'terminal_knee_extension' => _pick(
          en: 'Lockout Stability Guard',
          hi: 'स्थिर सीधापन सुरक्षा',
          ta: 'நேர்நிலை பாதுகாப்பு',
          te: 'స్థిరమైన సాగతీత రక్షణ',
          kn: 'ನೇರ ಸ್ಥಿರತೆ ರಕ್ಷಣೆ',
        ),
      'shoulder_abduction' => _pick(
          en: 'Trap Shrug Guard',
          hi: 'कंधा उचकने से सुरक्षा',
          ta: 'தோள் தூக்குதல் தடுப்பு',
          te: 'భుజం ఎగరవేత రక్షణ',
          kn: 'ಭುಜ ಏರುವಿಕೆ ತಡೆ',
        ),
      'glute_bridge' => _pick(
          en: 'Lumbar Arch Guard',
          hi: 'कमर आर्च सुरक्षा',
          ta: 'கீழ் முதுகு பாதுகாப்பு',
          te: 'నడుము వంపు రక్షణ',
          kn: 'ಸೊಂಟದ ಬಾಗುವಿಕೆ ತಡೆ',
        ),
      'single_leg_stance' => _pick(
          en: 'Fall Sway Guard',
          hi: 'असंतुलन सुरक्षा',
          ta: 'விழாமல் தடுக்கும் பாதுகாப்பு',
          te: 'సమతుల్యత రక్షణ',
          kn: 'ಬೀಳುವಿಕೆ ತಡೆ ರಕ್ಷಣೆ',
        ),
      _ => p.primaryFaultLabel,
    };
  }

  List<String> protocolSteps(ExerciseProtocol p) {
    if (lang == SupportedLanguage.en) return p.patientSteps;
    return switch (p.protocolId) {
      'standing_hip_abduction' => switch (lang) {
          SupportedLanguage.hi => const [
              'फ़ोन की ओर मुँह करके खड़े हों और हल्के सहारे के लिए बगल में मज़बूत कुर्सी रखें।',
              'ऊपरी शरीर को बिना झुकाए सीधा पैर धीरे-धीरे बगल में उठाएँ।',
              'घंटी की आवाज़ पर थोड़ी देर रुकें, फिर नियंत्रण के साथ पैर नीचे लाएँ।',
            ],
          SupportedLanguage.ta => const [
              'போனை நோக்கி நின்று, சமநிலைக்கு அருகில் ஒரு உறுதியான நாற்காலியைப் பிடித்துக் கொள்ளுங்கள்.',
              'உடலை சாய்க்காமல் நேராக உள்ள காலை மெதுவாக பக்கவாட்டில் உயர்த்துங்கள்.',
              'மணி ஒலிக்கும்போது சற்று நிறுத்தி, மெதுவாக காலை கீழே கொண்டு வாருங்கள்.',
            ],
          SupportedLanguage.te => const [
              'ఫోన్ వైపు నిలబడి, సమతుల్యత కోసం పక్కన దృఢమైన కుర్చీపై చేయి ఉంచండి.',
              'పై శరీరాన్ని వంచకుండా నిటారుగా ఉన్న కాలిని మెల్లగా పక్కకు ఎత్తండి.',
              'గంట శబ్దం వద్ద కొద్దిసేపు ఆగి, నెమ్మదిగా కాలిని కిందకు దించండి.',
            ],
          SupportedLanguage.kn => const [
              'ಫೋನ್ ಎದುರು ನಿಂತು, ಸಮತೋಲನಕ್ಕಾಗಿ ಪಕ್ಕದ ಗಟ್ಟಿ ಕುರ್ಚಿಯ ಮೇಲೆ ಕೈ ಇಡಿ.',
              'ದೇಹವನ್ನು ವಾಲಿಸದೆ ನೇರ ಕಾಲನ್ನು ನಿಧಾನವಾಗಿ ಪಕ್ಕಕ್ಕೆ ಎತ್ತಿರಿ.',
              'ಗಂಟೆ ಸದ್ದಾದಾಗ ಸ್ವಲ್ಪ ಹಿಡಿದಿಟ್ಟು, ನಿಧಾನವಾಗಿ ಕಾಲನ್ನು ಕೆಳಗಿಳಿಸಿ.',
            ],
          SupportedLanguage.en => p.patientSteps,
        },
      'mini_box_squat' => switch (lang) {
          SupportedLanguage.hi => const [
              'फ़ोन से 5–6 फ़ीट पीछे कंधों की चौड़ाई में पैर रखकर सीधे खड़े हों।',
              'कुर्सी पर बैठने की तरह धीरे-धीरे घुटने मोड़ें जब तक घंटी न बजे।',
              'घुटनों को पंजों की सीध में रखकर थोड़ी देर रुकें, फिर धीरे ऊपर उठें।',
            ],
          SupportedLanguage.ta => const [
              'போனில் இருந்து 5–6 அடி பின்னால் தோள்பட்டை அகலத்தில் நில்லுங்கள்.',
              'நாற்காலியில் அமர்வது போல் மணி ஒலிக்கும் வரை மெதுவாக முழங்காலை மடக்குங்கள்.',
              'முழங்கால்களை கால் விரல்களுக்கு நேராக வைத்து நிறுத்தி, மெதுவாக எழுங்கள்.',
            ],
          SupportedLanguage.te => const [
              'ఫోన్ నుండి 5–6 అడుగుల వెనుక భుజాల వెడల్పులో నిలబడండి.',
              'కుర్చీలో కూర్చున్నట్లుగా గంట వినిపించే వరకు మోకాళ్లను నెమ్మదిగా వంచండి.',
              'మోకాళ్లను కాలి వేళ్లకు నేరుగా ఉంచి ఆగి, నెమ్మదిగా పైకి లేవండి.',
            ],
          SupportedLanguage.kn => const [
              'ಫೋನ್‌ನಿಂದ 5–6 ಅಡಿ ಹಿಂದೆ ಭುಜದ ಅಗಲದಲ್ಲಿ ನಿಲ್ಲಿರಿ.',
              'ಕುರ್ಚಿಯಲ್ಲಿ ಕುಳಿತುಕೊಳ್ಳುವಂತೆ ಗಂಟೆ ಕೇಳಿಸುವವರೆಗೆ ಮೊಣಕಾಲುಗಳನ್ನು ನಿಧಾನವಾಗಿ ಬಾಗಿಸಿ.',
              'ಮೊಣಕಾಲುಗಳನ್ನು ಕಾಲ್ಬೆರಳುಗಳ ನೇರದಲ್ಲಿಟ್ಟು ಹಿಡಿದು, ನಿಧಾನವಾಗಿ ಮೇಲೆದ್ದೇಳಿ.',
            ],
          SupportedLanguage.en => p.patientSteps,
        },
      'terminal_knee_extension' => switch (lang) {
          SupportedLanguage.hi => const [
              'मज़बूत कुर्सी पर कैमरे की ओर बगल से आराम से बैठें ताकि पूरा पैर दिखे।',
              'जांघ की मांसपेशी को हल्का कसकर घुटने को धीरे-धीरे सीधा करें।',
              'घंटी बजने तक 3 सेकंड सीधा रोकें, फिर धीरे आराम से नीचे लाएँ।',
            ],
          SupportedLanguage.ta => const [
              'முழு காலும் தெரியும்படி உறுதியான நாற்காலியில் பக்கவாட்டில் அமருங்கள்.',
              'தொடை தசையை மெதுவாக இறுக்கி முழங்காலை நேராக்குங்கள்.',
              'மணி ஒலிக்கும் வரை 3 வினாடிகள் நேராக நிறுத்தி, மெதுவாக இறக்குங்கள்.',
            ],
          SupportedLanguage.te => const [
              'పూర్తి కాలు కనిపించేలా దృఢమైన కుర్చీలో పక్కగా సౌకర్యంగా కూర్చోండి.',
              'తొడ కండరాన్ని మెల్లగా బిగించి మోకాలిని నేరుగా సాగదీయండి.',
              'గంట వినిపించే వరకు 3 సెకన్లు అలాగే ఉంచి నెమ్మదిగా దించండి.',
            ],
          SupportedLanguage.kn => const [
              'ಪೂರ್ಣ ಕಾಲು ಕಾಣುವಂತೆ ಗಟ್ಟಿ ಕುರ್ಚಿಯಲ್ಲಿ ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿ ಆರಾಮವಾಗಿ ಕುಳಿತುಕೊಳ್ಳಿ.',
              'ತೊಡೆಯ ಸ್ನಾಯುವನ್ನು ಮೆಲ್ಲಗೆ ಬಿಗಿಗೊಳಿಸಿ ಮೊಣಕಾಲನ್ನು ನೇರಗೊಳಿಸಿ.',
              'ಗಂಟೆ ಕೇಳಿಸುವವರೆಗೆ 3 ಸೆಕೆಂಡ್ ನೇರವಾಗಿ ಹಿಡಿದು ನಿಧಾನವಾಗಿ ಕೆಳಗಿಳಿಸಿ.',
            ],
          SupportedLanguage.en => p.patientSteps,
        },
      'shoulder_abduction' => switch (lang) {
          SupportedLanguage.hi => const [
              'दोनों हाथ आराम से नीचे रखकर फ़ोन की ओर सीधे खड़े हों।',
              'अंगूठा ऊपर की ओर रखते हुए प्रभावित हाथ को धीरे-धीरे बगल से ऊपर उठाएँ।',
              'कंधे को कान से नीचे और ढीला रखें, थोड़ी देर रुकें और धीरे नीचे लाएँ।',
            ],
          SupportedLanguage.ta => const [
              'இரு கைகளையும் தளர்வாக வைத்து போனை நோக்கி நேராக நில்லுங்கள்.',
              'கட்டைவிரல் மேல்நோக்கி இருக்க, கையை மெதுவாக பக்கவாட்டில் உயர்த்துங்கள்.',
              'தோளை தளர்வாக கீழே வைத்து நிறுத்தி, மெதுவாக கையை இறக்குங்கள்.',
            ],
          SupportedLanguage.te => const [
              'రెండు చేతులను వదులుగా ఉంచి ఫోన్ వైపు నిటారుగా నిలబడండి.',
              'బొటనవేలు పైకి ఉండేలా చేతిని నెమ్మదిగా పక్కకు పైకెత్తండి.',
              'భుజాన్ని చెవికి దూరంగా వదులుగా ఉంచి ఆగి, నెమ్మదిగా దించండి.',
            ],
          SupportedLanguage.kn => const [
              'ಎರಡೂ ಕೈಗಳನ್ನು ಸಡಿಲವಾಗಿಟ್ಟು ಫೋನ್ ಎದುರು ನೇರವಾಗಿ ನಿಲ್ಲಿರಿ.',
              'ಹೆಬ್ಬೆರಳು ಮೇಲಕ್ಕೆ ಇರುವಂತೆ ಕೈಯನ್ನು ನಿಧಾನವಾಗಿ ಪಕ್ಕಕ್ಕೆ ಎತ್ತಿರಿ.',
              'ಭುಜವನ್ನು ಕಿವಿಯಿಂದ ಕೆಳಗಿಟ್ಟು ಸ್ವಲ್ಪ ಹಿಡಿದು, ನಿಧಾನವಾಗಿ ಕೆಳಗಿಳಿಸಿ.',
            ],
          SupportedLanguage.en => p.patientSteps,
        },
      'glute_bridge' => switch (lang) {
          SupportedLanguage.hi => const [
              'चटाई पर फ़ोन की ओर बगल से लेटें, घुटने मोड़कर पैर ज़मीन पर टिकाएँ।',
              'एड़ियों से हल्का ज़ोर देकर कमर को कंधे से घुटने की सीधी रेखा में उठाएँ।',
              'कमर को ज़्यादा न मोड़ें; 3 सेकंड रुकें और धीरे नीचे लाएँ।',
            ],
          SupportedLanguage.ta => const [
              'பாயில் பக்கவாட்டில் படுத்து, முழங்கால்களை மடக்கி பாதங்களை தரையில் வையுங்கள்.',
              'குதிகால்களால் அழுத்தி தோள் முதல் முழங்கால் வரை நேர்க்கோட்டில் இடுப்பை உயர்த்துங்கள்.',
              'கீழ் முதுகை அதிகம் வளைக்காமல் 3 வினாடிகள் நிறுத்தி மெதுவாக இறக்குங்கள்.',
            ],
          SupportedLanguage.te => const [
              'మ్యాట్‌పై పక్కగా పడుకుని, మోకాళ్లు వంచి పాదాలను నేలపై ఉంచండి.',
              'మడమలతో నొక్కి భుజాల నుండి మోకాళ్ల వరకు నేరుగా ఉండేలా తుంటిని ఎత్తండి.',
              'నడుమును అధికంగా వంచకుండా 3 సెకన్లు ఆగి నెమ్మదిగా కిందకు దించండి.',
            ],
          SupportedLanguage.kn => const [
              'ಚಾಪೆಯ ಮೇಲೆ ಪಕ್ಕಕ್ಕೆ ಮಲಗಿ, ಮೊಣಕಾಲು ಬಾಗಿಸಿ ಪಾದಗಳನ್ನು ನೆಲದ ಮೇಲಿಡಿ.',
              'ಹಿಮ್ಮಡಿಗಳಿಂದ ಒತ್ತಿ ಭುಜದಿಂದ ಮೊಣಕಾಲಿನವರೆಗೆ ನೇರ ರೇಖೆಯಲ್ಲಿ ಸೊಂಟ ಎತ್ತಿರಿ.',
              'ಬೆನ್ನನ್ನು ಅತಿಯಾಗಿ ಬಾಗಿಸದೆ 3 ಸೆಕೆಂಡ್ ಹಿಡಿದು ನಿಧಾನವಾಗಿ ಕೆಳಗಿಳಿಸಿ.',
            ],
          SupportedLanguage.en => p.patientSteps,
        },
      'single_leg_stance' => switch (lang) {
          SupportedLanguage.hi => const [
              'सुरक्षा के लिए मज़बूत कुर्सी या काउंटर के बगल में फ़ोन की ओर खड़े हों।',
              'सामने देखते हुए एक पैर को ज़मीन से कुछ इंच धीरे ऊपर उठाएँ।',
              'घंटी बजने तक शांत संतुलन रखें; अस्थिर लगे तो तुरंत कुर्सी पकड़ लें।',
            ],
          SupportedLanguage.ta => const [
              'பாதுகாப்பிற்காக உறுதியான நாற்காலி அருகே போனை நோக்கி நில்லுங்கள்.',
              'நேராகப் பார்த்தபடி ஒரு பாதத்தை தரையிலிருந்து சற்று உயர்த்துங்கள்.',
              'மணி ஒலிக்கும் வரை அமைதியாக சமநிலை காத்து, தேவைப்பட்டால் நாற்காலியைப் பிடியுங்கள்.',
            ],
          SupportedLanguage.te => const [
              'భద్రత కోసం దృఢమైన కుర్చీ పక్కన ఫోన్ వైపు నిలబడండి.',
              'నేరుగా చూస్తూ ఒక పాదాన్ని నేల నుండి కొద్దిగా పైకెత్తండి.',
              'గంట వినిపించే వరకు నిలకడగా ఉండి, అవసరమైతే కుర్చీని పట్టుకోండి.',
            ],
          SupportedLanguage.kn => const [
              'ಸುರಕ್ಷತೆಗಾಗಿ ಗಟ್ಟಿ ಕುರ್ಚಿಯ ಪಕ್ಕದಲ್ಲಿ ಫೋನ್ ಎದುರು ನಿಲ್ಲಿರಿ.',
              'ಮುಂದೆ ನೋಡುತ್ತಾ ಒಂದು ಪಾದವನ್ನು ನೆಲದಿಂದ ಸ್ವಲ್ಪ ಮೇಲೆತ್ತಿರಿ.',
              'ಗಂಟೆ ಕೇಳಿಸುವವರೆಗೆ ಶಾಂತವಾಗಿ ಸಮತೋಲನ ಕಾಪಾಡಿ; ಅಗತ್ಯವಿದ್ದರೆ ಕುರ್ಚಿ ಹಿಡಿಯಿರಿ.',
            ],
          SupportedLanguage.en => p.patientSteps,
        },
      _ => p.patientSteps,
    };
  }

  // ---------------------------------------------------------------------------
  // FLOOR CALIBRATION SCREEN
  // ---------------------------------------------------------------------------
  String get back => _pick(
        en: 'Back',
        hi: 'वापस',
        ta: 'பின்',
        te: 'వెనక్కి',
        kn: 'ಹಿಂದೆ',
      );

  String get twoQuickSteps => _pick(
        en: 'Two quick steps before we start tracking',
        hi: 'ट्रैकिंग शुरू करने से पहले दो आसान चरण',
        ta: 'கண்காணிப்புக்கு முன் இரண்டு எளிய படிகள்',
        te: 'ట్రాకింగ్ ప్రారంభానికి ముందు రెండు సులభమైన దశలు',
        kn: 'ಟ್ರ್ಯಾಕಿಂಗ್ ಪ್ರಾರಂಭಿಸುವ ಮೊದಲು ಎರಡು ಸುಲಭ ಹಂತಗಳು',
      );

  String get step1WatchMira => _pick(
        en: 'Watch Mira & check your form',
        hi: 'मीरा को देखें और सही मुद्रा समझें',
        ta: 'மீராவைப் பார்த்து சரியான முறையைப் பாருங்கள்',
        te: 'మీరాను చూసి సరైన విధానం తెలుసుకోండి',
        kn: 'ಮೀರಾ ಅವರನ್ನು ನೋಡಿ ಸರಿಯಾದ ಭಂಗಿ ತಿಳಿಯಿರಿ',
      );

  String safeLimitClothingNote(String doctor, double ceilingDeg) => _pick(
        en: '$doctor set your safe limit at ${ceilingDeg.toStringAsFixed(0)}°. Wearing a kurta or saree? Stand at a slight 30° angle — we pause gently if cloth covers a joint.',
        hi: '$doctor ने आपकी सुरक्षित सीमा ${ceilingDeg.toStringAsFixed(0)}° तय की है। कुर्ता या साड़ी पहनी है? हल्का 30° तिरछा खड़े हों — कपड़ा जोड़ ढके तो ऐप अपने आप रुक जाता है।',
        ta: '$doctor உங்கள் பாதுகாப்பு வரம்பை ${ceilingDeg.toStringAsFixed(0)}° ஆக அமைத்துள்ளார். தளர்வான உடை அணிந்திருந்தால் 30° சாய்வாக நில்லுங்கள் — உடை மூட்டை மறைத்தால் செயலி அமைதியாக நிறுத்தும்.',
        te: '$doctor మీ సురక్షిత పరిమితిని ${ceilingDeg.toStringAsFixed(0)}° గా నిర్ణయించారు. కుర్తా లేదా చీర ధరించారా? కొద్దిగా 30° కోణంలో నిలబడండి — బట్ట కీలును కప్పితే యాప్ మెల్లగా ఆగుతుంది.',
        kn: '$doctor ನಿಮ್ಮ ಸುರಕ್ಷಿತ ಮಿತಿಯನ್ನು ${ceilingDeg.toStringAsFixed(0)}° ಗೆ ನಿಗದಿಪಡಿಸಿದ್ದಾರೆ. ಕುರ್ತಾ ಅಥವಾ ಸೀರೆ ಧರಿಸಿದ್ದೀರಾ? ಸ್ವಲ್ಪ 30° ಕೋನದಲ್ಲಿ ನಿಲ್ಲಿ — ಬಟ್ಟೆ ಕೀಲನ್ನು ಮರೆಮಾಡಿದರೆ ಆ್ಯಪ್ ಶಾಂತವಾಗಿ ನಿಲ್ಲುತ್ತದೆ.',
      );

  String get step2PropPhone => _pick(
        en: 'Prop phone on floor (10s)',
        hi: 'फ़ोन को ज़मीन पर टिकाएँ (10 सेकंड)',
        ta: 'போனை தரையில் சாய்த்து வையுங்கள் (10 வினாடி)',
        te: 'ఫోన్‌ను నేలపై ఆనించి పెట్టండి (10 సెకన్లు)',
        kn: 'ಫೋನ್ ಅನ್ನು ನೆಲದ ಮೇಲೆ ಒರಗಿಸಿ (10 ಸೆಕೆಂಡ್)',
      );

  String get propPhoneInstructions => _pick(
        en: 'Lean your phone against a wall or water bottle and step back 5–6 feet until your whole body fits cleanly.',
        hi: 'फ़ोन को दीवार या पानी की बोतल के सहारे ज़मीन पर टिकाएँ और 5–6 फ़ीट पीछे खड़े हों ताकि पूरा शरीर दिखे।',
        ta: 'போனை சுவர் அல்லது தண்ணீர் பாட்டிலில் சாய்த்து வைத்து, முழு உடலும் தெரிய 5–6 அடி பின்னால் நில்லுங்கள்.',
        te: 'ఫోన్‌ను గోడ లేదా నీటి బాటిల్‌కు ఆనించి, పూర్తి శరీరం కనిపించేలా 5–6 అడుగులు వెనక్కి నిలబడండి.',
        kn: 'ಫೋನ್ ಅನ್ನು ಗೋಡೆ ಅಥವಾ ನೀರಿನ ಬಾಟಲಿಗೆ ಒರಗಿಸಿ, ಪೂರ್ಣ ದೇಹ ಕಾಣುವಂತೆ 5–6 ಅಡಿ ಹಿಂದೆ ನಿಲ್ಲಿರಿ.',
      );

  String get simulatedImuLabel => _pick(
        en: 'Simulated IMU Tilt (Desktop Demo)',
        hi: 'सिम्युलेटेड IMU झुकाव (डेस्कटॉप डेमो)',
        ta: 'IMU சாய்வு சோதனை (டெஸ்க்டாப் டெமோ)',
        te: 'సిమ్యులేటెడ్ IMU టిల్ట్ (డెస్క్‌టాప్ డెమో)',
        kn: 'ಸಿಮ್ಯುಲೇಟೆಡ್ IMU ಓರೆ (ಡೆಸ್ಕ್‌ಟಾಪ್ ಡೆಮೊ)',
      );

  String get naive2dCamera => _pick(
        en: 'Naive 2D camera',
        hi: 'सामान्य 2D कैमरा',
        ta: 'சாதாரண 2D கேமரா',
        te: 'సాధారణ 2D కెమెరా',
        kn: 'ಸಾಮಾನ್ಯ 2D ಕ್ಯಾಮೆರಾ',
      );

  String get physio3dImu => _pick(
        en: 'PhysioMirror 3D IMU',
        hi: 'PhysioMirror 3D IMU',
        ta: 'PhysioMirror 3D IMU',
        te: 'PhysioMirror 3D IMU',
        kn: 'PhysioMirror 3D IMU',
      );

  String get voiceReadyZeroVideo => _pick(
        en: 'Voice ready · Zero video saved',
        hi: 'आवाज़ तैयार · कोई वीडियो सेव नहीं',
        ta: 'குரல் தயார் · வீடியோ சேமிக்கப்படாது',
        te: 'వాయిస్ సిద్ధం · వీడియో సేవ్ కాదు',
        kn: 'ಧ್ವನಿ ಸಿದ್ಧ · ವೀಡಿಯೊ ಉಳಿಸುವುದಿಲ್ಲ',
      );

  String get beginLiveTracking => _pick(
        en: 'Begin Live Camera Tracking',
        hi: 'लाइव कैमरा ट्रैकिंग शुरू करें',
        ta: 'நேரடி கேமரா கண்காணிப்பைத் தொடங்கு',
        te: 'లైవ్ కెమెరా ట్రాకింగ్ ప్రారంభించండి',
        kn: 'ನೇರ ಕ್ಯಾಮೆರಾ ಟ್ರ್ಯಾಕಿಂಗ್ ಪ್ರಾರಂಭಿಸಿ',
      );

  // ---------------------------------------------------------------------------
  // LIVE SESSION FLOOR HUD
  // ---------------------------------------------------------------------------
  String get liveWebcamTab => _pick(
        en: 'Live Webcam',
        hi: 'लाइव कैमरा',
        ta: 'நேரடி கேமரா',
        te: 'లైవ్ కెమెరా',
        kn: 'ನೇರ ಕ್ಯಾಮೆರಾ',
      );

  String get guidedDemoTab => _pick(
        en: 'Guided Demo',
        hi: 'गाइडेड डेमो',
        ta: 'வழிகாட்டி டெமோ',
        te: 'గైడెడ్ డెమో',
        kn: 'ಮಾರ್ಗದರ್ಶಿ ಡೆಮೊ',
      );

  String get cleanRepsCaps => _pick(
        en: 'CLEAN REPS',
        hi: 'सही दोहराव',
        ta: 'சரியான முறை',
        te: 'సరైన రెప్స్',
        kn: 'ಸರಿಯಾದ ಅಭ್ಯಾಸ',
      );

  String get imuTiltLockCaps => _pick(
        en: 'IMU TILT LOCK',
        hi: 'IMU झुकाव लॉक',
        ta: 'IMU சாய்வு பூட்டு',
        te: 'IMU టిల్ట్ లాక్',
        kn: 'IMU ಓರೆ ಲಾಕ್',
      );

  String get formGuardCaps => _pick(
        en: 'FORM GUARD',
        hi: 'मुद्रा सुरक्षा',
        ta: 'நிலை பாதுகாப்பு',
        te: 'భంగిమ రక్షణ',
        kn: 'ಭಂಗಿ ರಕ್ಷಣೆ',
      );

  String get liveAudioOutCaps => _pick(
        en: 'LIVE AUDIO OUT',
        hi: 'लाइव आवाज़ मार्गदर्शन',
        ta: 'நேரடி குரல் வழிகாட்டி',
        te: 'లైవ్ వాయిస్ మార్గదర్శి',
        kn: 'ನೇರ ಧ್ವನಿ ಮಾರ್ಗದರ್ಶನ',
      );

  String get depthChimeActive => _pick(
        en: 'Depth chime active',
        hi: 'डेप्थ चाइम चालू',
        ta: 'ஆழ ஒலி செயலில்',
        te: 'డెప్త్ చైమ్ యాక్టివ్',
        kn: 'ಡೆಪ್ತ್ ಚೈಮ್ ಸಕ್ರಿಯ',
      );

  String get audioMuted => _pick(
        en: 'Audio muted',
        hi: 'आवाज़ बंद',
        ta: 'ஒலி முடக்கப்பட்டது',
        te: 'ఆడియో మ్యూట్',
        kn: 'ಧ್ವನಿ ಮ್ಯೂಟ್',
      );

  String get finishDoctorCard => _pick(
        en: 'Finish & Doctor Card',
        hi: 'पूरा करें व डॉक्टर कार्ड देखें',
        ta: 'முடித்து டாக்டர் கார்டு பார்',
        te: 'పూర్తి చేసి డాక్టర్ కార్డ్ చూడండి',
        kn: 'ಮುಗಿಸಿ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ನೋಡಿ',
      );

  String get exerciseStoppedSafely => _pick(
        en: 'Exercise Stopped Safely',
        hi: 'अभ्यास सुरक्षित रूप से रोका गया',
        ta: 'பயிற்சி பாதுகாப்பாக நிறுத்தப்பட்டது',
        te: 'వ్యాయామం సురక్షితంగా ఆపబడింది',
        kn: 'ವ್ಯಾಯಾಮ ಸುರಕ್ಷಿತವಾಗಿ ನಿಲ್ಲಿಸಲಾಗಿದೆ',
      );

  String get restCalmBreath => _pick(
        en: 'Take a calm breath and rest. Never push through sharp joint pain.',
        hi: 'शांत साँस लें और आराम करें। तेज़ दर्द में कभी अभ्यास जारी न रखें।',
        ta: 'அமைதியாக மூச்சு விட்டு ஓய்வெடுங்கள். கூர்மையான வலியில் தொடர வேண்டாம்.',
        te: 'ప్రశాంతంగా శ్వాస తీసుకుని విశ్రాంతి తీసుకోండి. తీవ్రమైన నొప్పిలో కొనసాగవద్దు.',
        kn: 'ಶಾಂತವಾಗಿ ಉಸಿರಾಡಿ ವಿಶ್ರಾಂತಿ ಪಡೆಯಿರಿ. ತೀವ್ರ ನೋವಿನಲ್ಲಿ ಮುಂದುವರಿಯಬೇಡಿ.',
      );

  String get ratePainViewCard => _pick(
        en: 'Rate Pain & View Doctor Card',
        hi: 'दर्द दर्ज करें और डॉक्टर कार्ड देखें',
        ta: 'வலியைப் பதிந்து டாக்டர் கார்டு பார்',
        te: 'నొప్పి నమోదు చేసి డాక్టర్ కార్డ్ చూడండి',
        kn: 'ನೋವು ದಾಖಲಿಸಿ ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ನೋಡಿ',
      );

  String get startFreshSet => _pick(
        en: 'Start Fresh Set',
        hi: 'नया सेट शुरू करें',
        ta: 'புதிய செட் தொடங்கு',
        te: 'కొత్త సెట్ ప్రారంభించండి',
        kn: 'ಹೊಸ ಸೆಟ್ ಪ್ರಾರಂಭಿಸಿ',
      );

  String get looseClothingBanner => _pick(
        en: 'Loose clothing detected — turn 30° sideways (fault scoring paused)',
        hi: 'ढीले कपड़ों से जोड़ ढक रहा है — थोड़ा 30° तिरछा घूमें (गलती जाँच रुकी है)',
        ta: 'தளர்வான உடை கண்டறியப்பட்டது — 30° பக்கவாட்டில் திரும்புங்கள்',
        te: 'వదులైన బట్టలు గుర్తించబడ్డాయి — 30° పక్కకు తిరగండి',
        kn: 'ಸಡಿಲ ಬಟ್ಟೆ ಪತ್ತೆಯಾಗಿದೆ — 30° ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿ',
      );

  String get targetFormMira => _pick(
        en: 'Target Form · Mira',
        hi: 'सही मुद्रा · मीरा',
        ta: 'சரியான நிலை · மீரா',
        te: 'సరైన భంగిమ · మీరా',
        kn: 'ಸರಿಯಾದ ಭಂಗಿ · ಮೀರಾ',
      );

  String get quickTestControls => _pick(
        en: 'Quick Test Controls',
        hi: 'त्वरित परीक्षण नियंत्रण',
        ta: 'விரைவு சோதனை கட்டுப்பாடுகள்',
        te: 'త్వరిత పరీక్ష నియంత్రణలు',
        kn: 'ತ್ವರಿತ ಪರೀಕ್ಷಾ ನಿಯಂತ್ರಣಗಳು',
      );

  // ---------------------------------------------------------------------------
  // ASK MIRA CHATBOT
  // ---------------------------------------------------------------------------
  String get miraCareGuideTitle => _pick(
        en: 'Ask Mira AI · Care Assistant',
        hi: 'मीरा AI · स्वास्थ्य सहायक',
        ta: 'மீரா AI · பராமரிப்பு உதவியாளர்',
        te: 'మీరా AI · సంరక్షణ సహాయకురాలు',
        kn: 'ಮೀರಾ AI · ಆರೈಕೆ ಸಹಾಯಕಿ',
      );

  String get chatbotSafetyNotice => _pick(
        en: 'Guidance aid only — never diagnoses or prescribes exercises. For sharp pain, swelling, or dizziness, stop right away and contact your physiotherapist.',
        hi: 'यह केवल मार्गदर्शन सहायक है — यह निदान नहीं करता। तेज़ दर्द, सूजन या चक्कर आने पर तुरंत रुकें और अपने फ़िज़ियोथेरेपिस्ट से संपर्क करें।',
        ta: 'வழிகாட்டல் உதவி மட்டுமே — நோய் கண்டறியாது. கூர்மையான வலி, வீக்கம் அல்லது தலைச்சுற்றல் வந்தால் உடனே நிறுத்தி மருத்துவரை அணுகவும்.',
        te: 'మార్గదర్శక సహాయం మాత్రమే — వ్యాధి నిర్ధారణ చేయదు. తీవ్రమైన నొప్పి, వాపు లేదా తలతిరగడం వస్తే వెంటనే ఆపి వైద్యుడిని సంప్రదించండి.',
        kn: 'ಮಾರ್ಗದರ್ಶನ ಸಹಾಯ ಮಾತ್ರ — ರೋಗನಿರ್ಣಯ ಮಾಡುವುದಿಲ್ಲ. ತೀವ್ರ ನೋವು, ಊತ ಅಥವಾ ತಲೆತಿರುಗುವಿಕೆ ಬಂದರೆ ತಕ್ಷಣ ನಿಲ್ಲಿಸಿ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ.',
      );

  String get quickQuestionsTitle => _pick(
        en: 'Quick questions',
        hi: 'त्वरित प्रश्न',
        ta: 'விரைவான கேள்விகள்',
        te: 'త్వరిత ప్రశ్నలు',
        kn: 'ತ್ವರಿತ ಪ್ರಶ್ನೆಗಳು',
      );

  String get stopContactClinician => _pick(
        en: 'Stop exercise & contact your clinician',
        hi: 'अभ्यास रोकें और डॉक्टर से संपर्क करें',
        ta: 'பயிற்சியை நிறுத்தி மருத்துவரை அணுகவும்',
        te: 'వ్యాయామం ఆపి మీ వైద్యుడిని సంప్రదించండి',
        kn: 'ವ್ಯಾಯಾಮ ನಿಲ್ಲಿಸಿ ನಿಮ್ಮ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ',
      );

  // ---------------------------------------------------------------------------
  // DOCTOR CARD & PHYSICIAN CONSOLE
  // ---------------------------------------------------------------------------
  String get sessionSummaryHeader => _pick(
        en: 'Session Summary & Doctor Card',
        hi: 'सत्र सारांश और डॉक्टर कार्ड',
        ta: 'பயிற்சி சுருக்கம் & டாக்டர் கார்டு',
        te: 'సెషన్ సారాంశం & డాక్టర్ కార్డ్',
        kn: 'ಅಭ್ಯಾಸ ಸಾರಾಂಶ ಮತ್ತು ಡಾಕ್ಟರ್ ಕಾರ್ಡ್',
      );

  String get painQuestionTitle => _pick(
        en: 'How comfortable does your joint feel right now?',
        hi: 'अभी आपका जोड़ कैसा महसूस कर रहा है? (दर्द स्तर 0–10)',
        ta: 'இப்போது உங்கள் மூட்டு எவ்வளவு வசதியாக உள்ளது? (வலி 0–10)',
        te: 'ఇప్పుడు మీ కీలు ఎలా అనిపిస్తోంది? (నొప్పి స్థాయి 0–10)',
        kn: 'ಈಗ ನಿಮ್ಮ ಕೀಲು ಹೇಗೆ ಅನಿಸುತ್ತಿದೆ? (ನೋವಿನ ಮಟ್ಟ 0–10)',
      );

  String get shareOnWhatsApp => _pick(
        en: 'Share 12 KB Doctor Card on WhatsApp',
        hi: 'WhatsApp पर 12 KB डॉक्टर कार्ड भेजें',
        ta: 'WhatsApp-இல் 12 KB டாக்டர் கார்டை பகிரவும்',
        te: 'WhatsApp లో 12 KB డాక్టర్ కార్డ్ పంపండి',
        kn: 'WhatsApp ನಲ್ಲಿ 12 KB ಡಾಕ್ಟರ್ ಕಾರ್ಡ್ ಕಳುಹಿಸಿ',
      );

  String get copySummary => _pick(
        en: 'Copy Summary',
        hi: 'सारांश कॉपी करें',
        ta: 'சுருக்கத்தை நகலெடு',
        te: 'సారాంశం కాపీ చేయండి',
        kn: 'ಸಾರಾಂಶ ಕಾಪಿ ಮಾಡಿ',
      );

  String get previewSvgCard => _pick(
        en: 'Preview ≤12 KB SVG',
        hi: '≤12 KB SVG कार्ड देखें',
        ta: '≤12 KB SVG முன்னோட்டம்',
        te: '≤12 KB SVG ప్రివ్యూ',
        kn: '≤12 KB SVG ಮುನ್ನೋಟ',
      );

  String get openPhysicianPortal => _pick(
        en: 'Open Physician View',
        hi: 'डॉक्टर डैशबोर्ड खोलें',
        ta: 'மருத்துவர் பார்வையைத் திற',
        te: 'డాక్టర్ పోర్టల్ తెరవండి',
        kn: 'ವೈದ್ಯರ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್ ತೆರೆಯಿರಿ',
      );

  String get returnHome => _pick(
        en: 'Back to Today',
        hi: 'आज की योजना पर लौटें',
        ta: 'இன்றைய திட்டத்திற்குத் திரும்பு',
        te: 'ఈరోజు ప్రణాళికకు తిరిగి వెళ్ళండి',
        kn: 'ಇಂದಿನ ಯೋಜನೆಗೆ ಹಿಂತಿರುಗಿ',
      );

  String get physicianConsoleTitle => _pick(
        en: 'Physician Report Console',
        hi: 'चिकित्सक रिपोर्ट और सुरक्षित सीमा नियंत्रण',
        ta: 'மருத்துவர் அறிக்கை & பாதுகாப்பு வரம்பு',
        te: 'వైద్యుల నివేదిక & సురక్షిత పరిమితి కన్సోల్',
        kn: 'ವೈದ್ಯರ ವರದಿ ಮತ್ತು ಸುರಕ್ಷಿತ ಮಿತಿ ನಿಯಂತ್ರಣ',
      );

  String get safeRomCeilingControls => _pick(
        en: 'Safe ROM Ceiling & Prescription Controls',
        hi: 'सुरक्षित ROM सीमा और अभ्यास निर्धारण',
        ta: 'பாதுகாப்பு ROM வரம்பு & பயிற்சி அமைப்பு',
        te: 'సురక్షిత ROM పరిమితి & ప్రిస్క్రిప్షన్ నియంత్రణలు',
        kn: 'ಸುರಕ್ಷಿತ ROM ಮಿತಿ ಮತ್ತು ಅಭ್ಯಾಸ ನಿಯಂತ್ರಣ',
      );

  String get saveSafeCeiling => _pick(
        en: 'Save Safe Ceiling',
        hi: 'सुरक्षित सीमा सहेजें',
        ta: 'பாதுகாப்பு வரம்பை சேமி',
        te: 'సురక్షిత పరిమితిని సేవ్ చేయండి',
        kn: 'ಸುರಕ್ಷಿತ ಮಿತಿ ಉಳಿಸಿ',
      );

  String get sevenDayRomTrend => _pick(
        en: '7-Day Peak ROM Progression',
        hi: '7-दिन का अधिकतम ROM रुझान',
        ta: '7-நாள் ROM முன்னேற்றம்',
        te: '7-రోజుల గరిష్ట ROM పురోగతి',
        kn: '7-ದಿನಗಳ ಗರಿಷ್ಠ ROM ಪ್ರಗತಿ',
      );

  String get faultBreakdownTitle => _pick(
        en: 'Compensation Fault Breakdown',
        hi: 'मुद्रा सुधार और त्रुटि विवरण',
        ta: 'தவறு வகை பகுப்பாய்வு',
        te: 'భంగిమ లోపాల విశ్లేషణ',
        kn: 'ಭಂಗಿ ದೋಷಗಳ ವಿವರ',
      );

  String get structuredProgressNote => _pick(
        en: 'Structured Clinical Progress Note',
        hi: 'साप्ताहिक क्लिनिकल प्रगति सारांश',
        ta: 'வாராந்திர மருத்துவ முன்னேற்றக் குறிப்பு',
        te: 'వారపు క్లినికల్ పురోగతి సారాంశం',
        kn: 'ವಾರದ ವೈದ್ಯಕೀಯ ಪ್ರಗತಿ ಸಾರಾಂಶ',
      );

  String get phaseReady => _pick(
        en: 'READY',
        hi: 'तैयार',
        ta: 'தயார்',
        te: 'సిద్ధం',
        kn: 'ಸಿದ್ಧ',
      );

  String get phaseMove => _pick(
        en: 'MOVE',
        hi: 'अभ्यास',
        ta: 'இயக்கம்',
        te: 'కదలిక',
        kn: 'ಚಲನೆ',
      );

  String get phaseHold => _pick(
        en: 'HOLD',
        hi: 'रोकें',
        ta: 'நிறுத்து',
        te: 'ఆగండి',
        kn: 'ಹಿಡಿಯಿರಿ',
      );

  String get phaseReturn => _pick(
        en: 'RETURN',
        hi: 'वापस',
        ta: 'திரும்பு',
        te: 'తిరిగి',
        kn: 'ಹಿಂತಿರುಗಿ',
      );

  String get phaseStopped => _pick(
        en: 'STOPPED',
        hi: 'रुका हुआ',
        ta: 'நிறுத்தப்பட்டது',
        te: 'ఆపబడింది',
        kn: 'ನಿಲ್ಲಿಸಲಾಗಿದೆ',
      );

  // ---------------------------------------------------------------------------
  // WARM MILESTONE ENCOURAGEMENT & SPLASH SCREEN COPY
  // ---------------------------------------------------------------------------
  String milestonePraise(int cleanReps, int targetReps) {
    if (cleanReps >= targetReps) {
      return _pick(
        en: 'Wonderful work! Set complete, take a gentle breath.',
        hi: 'शानदार! आपका सेट पूरा हो गया, अब आराम से साँस लें।',
        ta: 'அருமை! பயிற்சி செட் முடிந்தது, நிதானமாக மூச்சு விடுங்கள்.',
        te: 'అద్భుతం! మీ సెట్ పూర్తయింది, ప్రశాంతంగా ఊపిరి పీల్చుకోండి.',
        kn: 'ಅದ್ಭುತ! ನಿಮ್ಮ ಸೆಟ್ ಪೂರ್ಣಗೊಂಡಿತು, ಈಗ ಆರಾಮವಾಗಿ ಉಸಿರಾಡಿ.',
      );
    }
    if (cleanReps == 1) {
      return _pick(
        en: 'Great first repetition, keep that smooth pace.',
        hi: 'पहला अभ्यास बहुत अच्छा रहा, इसी आरामदायक गति से जारी रखें।',
        ta: 'முதல் முயற்சி அருமை, இதே மென்மையான வேகத்தில் தொடருங்கள்.',
        te: 'మొదటి రిపీట్ చాలా బాగుంది, ఇదే నెమ్మదైన వేగంతో కొనసాగించండి.',
        kn: 'ಮೊದಲ ಅಭ್ಯಾಸ ತುಂಬಾ ಚೆನ್ನಾಗಿದೆ, ಇದೇ ನಿಧಾನ ಗತಿಯಲ್ಲಿ ಮುಂದುವರಿಸಿ.',
      );
    }
    final half = (targetReps / 2).ceil();
    if (cleanReps == half && targetReps >= 4) {
      return _pick(
        en: 'Halfway there, your alignment looks steady and strong.',
        hi: 'आधा सेट पूरा हो गया, आपकी मुद्रा बहुत संतुलित है।',
        ta: 'பாதி முடிந்துவிட்டது, உங்கள் நிலை மிகவும் சீராக உள்ளது.',
        te: 'సగం పూర్తయింది, మీ భంగిమ చాలా స్థిరంగా ఉంది.',
        kn: 'ಅರ್ಧ ಪೂರ್ಣಗೊಂಡಿದೆ, ನಿಮ್ಮ ಭಂಗಿ ತುಂಬಾ ಸ್ಥಿರವಾಗಿದೆ.',
      );
    }
    return '';
  }

  String get splashTagline => _pick(
        en: 'Your Offline Home Physiotherapy Coach',
        hi: 'आपका ऑफ़लाइन होम फ़िज़ियोथेरेपी कोच',
        ta: 'உங்கள் ஆஃப்லைன் வீட்டு பிசியோதெரபி பயிற்சியாளர்',
        te: 'మీ ఆఫ్‌లైన్ హోమ్ ఫిజియోథెరపీ కోచ్',
        kn: 'ನಿಮ್ಮ ಆಫ್‌ಲೈನ್ ಮನೆ ಫಿಸಿಯೋಥೆರಪಿ ಕೋಚ್',
      );

  String get splashTrustLine => _pick(
        en: '3D Pose Guidance · 100% On-Device · Zero Video Saved',
        hi: '3D पोज़ मार्गदर्शन · 100% ऑफ़लाइन · कोई वीडियो सेव नहीं',
        ta: '3D போஸ் வழிகாட்டி · 100% ஆஃப்லைன் · வீடியோ சேமிப்பில்லை',
        te: '3D పోజ్ మార్గదర్శనం · 100% ఆఫ్‌లైన్ · వీడియో సేవ్ కాదు',
        kn: '3D ಪೋಸ್ ಮಾರ್ಗದರ್ಶನ · 100% ಆಫ್‌ಲೈನ್ · ವೀಡಿಯೊ ಉಳಿಸುವುದಿಲ್ಲ',
      );

  String get splashContinue => _pick(
        en: 'Enter Studio',
        hi: 'शुरू करें',
        ta: 'தொடரவும்',
        te: 'ప్రారంభించండి',
        kn: 'ಮುಂದುವರಿಸಿ',
      );
}
