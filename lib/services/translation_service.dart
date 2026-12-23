import 'dart:convert';

import 'package:http/http.dart' as http;

class TranslationService {
  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final url = Uri.https('api.mymemory.translated.net', '/get', {
      'q': text,
      'langpair': '$sourceLanguage|$targetLanguage',
    });

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data['responseStatus'] == 200) {
        return data['responseData']['translatedText'];
      }
    }

    throw Exception('Translation failed. Please try again.');
  }
}
