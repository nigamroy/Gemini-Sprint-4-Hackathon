/// Non-web stub for NaturalWebSpeech (native mobile uses FlutterTts).
class NaturalWebSpeech {
  bool get isSpeaking => false;

  static String formatForNaturalSpeech(String raw) {
    return raw
        .replaceAll(' — ', ', ')
        .replaceAll('—', ', ')
        .replaceAll(' · ', ', ')
        .replaceAll(' | ', ', ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool speak(
    String rawText, {
    required String bcp47,
    required bool urgent,
  }) =>
      false;

  void stop() {}

  void dispose() {}
}
