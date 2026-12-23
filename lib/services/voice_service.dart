import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  final FlutterTts flutterTts = FlutterTts();

  Future<void> speak({required String text, required String language}) async {
    if (text.trim().isEmpty) return;

    await flutterTts.stop();
    await flutterTts.setLanguage(language);
    await flutterTts.setSpeechRate(0.45);
    await flutterTts.setPitch(1.0);
    await flutterTts.speak(text);
  }

  Future<void> stop() async {
    await flutterTts.stop();
  }
}
