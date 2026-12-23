import 'dart:io';
import 'dart:convert';
import 'dart:ui' show instantiateImageCodec, ImageByteFormat;

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../services/translation_service.dart';
import '../services/voice_service.dart';

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key});

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen> {
  final TextEditingController textController = TextEditingController();
  final TranslationService translationService = TranslationService();
  final VoiceService voiceService = VoiceService();
  final ImagePicker imagePicker = ImagePicker();

  File? selectedImage;

  String sourceLanguage = 'en';
  String targetLanguage = 'it';

  String translatedText = '';
  String errorMessage = '';

  bool isLoading = false;
  bool isScanningImage = false;

  final Color purple = const Color(0xFF9678A8);
  final Color darkPurple = const Color(0xFF493A4D);

  String getVoiceLanguage(String language) {
    switch (language) {
      case 'en':
        return 'en-US';
      case 'it':
        return 'it-IT';
      case 'ar':
        return 'ar-SA';
      default:
        return 'en-US';
    }
  }

  Future<void> speakOriginalText() async {
    await voiceService.speak(
      text: textController.text,
      language: getVoiceLanguage(sourceLanguage),
    );
  }

  Future<void> speakTranslatedText() async {
    await voiceService.speak(
      text: translatedText,
      language: getVoiceLanguage(targetLanguage),
    );
  }

  Future<void> translateText() async {
    if (textController.text.trim().isEmpty) {
      setState(() {
        errorMessage = 'Please enter text to translate.';
        translatedText = '';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = '';
      translatedText = '';
    });

    try {
      final text = textController.text.trim();
      final from = sourceLanguage;
      final to = targetLanguage;
      final parts = <String>[];
      String part = '';
      // MyMemory accepts up to 500 UTF-8 bytes per request.
      for (final rune in text.runes) {
        final character = String.fromCharCode(rune);
        if (utf8.encode(part + character).length > 450) {
          final space = part.lastIndexOf(RegExp(r'\s'));
          if (space > 0) {
            parts.add(part.substring(0, space));
            part = part.substring(space + 1);
          } else {
            parts.add(part);
            part = '';
          }
        }
        part += character;
      }
      if (part.isNotEmpty) parts.add(part);
      final results = <String>[];
      for (final chunk in parts) {
        results.add(
          from == to
              ? chunk
              : await translationService.translate(
                  text: chunk,
                  sourceLanguage: from,
                  targetLanguage: to,
                ),
        );
      }
      final result = results.join(' ');

      if (!mounted) return;

      setState(() {
        translatedText = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Translation failed. Please try again.';
        isLoading = false;
      });
    }
  }

  Future<void> pickImageAndTranslate() async {
    try {
      final image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      await scanImage(File(image.path));
    } catch (e) {
      if (!mounted) return;
      setState(() => errorMessage = 'Could not open the image.');
    }
  }

  Future<void> translateSample(String assetPath) async {
    setState(() {
      isScanningImage = true;
      errorMessage = '';
      sourceLanguage = 'it';
      if (targetLanguage == 'it') targetLanguage = 'en';
    });
    Directory? folder;
    try {
      final data = await rootBundle.load(assetPath);
      folder = await Directory.systemTemp.createTemp('peregrina_');
      final file = File('${folder.path}/sample.png');
      // Decode the bundled image and save it as PNG for ML Kit.
      final codec = await instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (png == null) throw Exception('Image decoding failed');
      await file.writeAsBytes(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
      );
      if (!mounted) return;
      await scanImage(file, sampleAsset: assetPath);
    } catch (e) {
      if (!mounted) return;
      setState(() => errorMessage = 'Could not read the sample image.');
    } finally {
      if (folder != null) await folder.delete(recursive: true);
      if (mounted) setState(() => isScanningImage = false);
    }
  }

  String? selectedSample;

  Future<void> scanImage(File file, {String? sampleAsset}) async {
    setState(() {
      selectedSample = sampleAsset;
      selectedImage = sampleAsset == null ? file : null;
      errorMessage = '';
      translatedText = '';
      textController.clear();
      isScanningImage = true;
    });
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(file.path),
      );
      if (!mounted) return;
      if (result.text.trim().isEmpty) {
        setState(
          () => errorMessage = 'No text found. Please try another photo.',
        );
        return;
      }
      setState(() => textController.text = result.text.trim());
      await translateText();
    } catch (e) {
      if (mounted)
        setState(() => errorMessage = 'Could not read the selected image.');
    } finally {
      await recognizer.close();
      if (mounted) setState(() => isScanningImage = false);
    }
  }

  Widget sampleCard(String path, String title) {
    return InkWell(
      onTap: isScanningImage || isLoading ? null : () => translateSample(path),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              path,
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: darkPurple),
          ),
        ],
      ),
    );
  }

  void swapLanguages() {
    setState(() {
      final oldSource = sourceLanguage;
      sourceLanguage = targetLanguage;
      targetLanguage = oldSource;
      translatedText = '';
      errorMessage = '';
    });
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFEF6F0),
        title: Text(
          'Translation',
          style: TextStyle(color: darkPurple, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lost in words?',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: darkPurple,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Translate and explore new languages.',
              style: TextStyle(
                fontSize: 15,
                color: darkPurple.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 25),
            Row(
              children: [
                Expanded(
                  child: languageDropdown(
                    value: sourceLanguage,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        sourceLanguage = value;
                        translatedText = '';
                        errorMessage = '';
                      });
                    },
                  ),
                ),
                IconButton(
                  onPressed: isLoading || isScanningImage
                      ? null
                      : swapLanguages,
                  icon: Icon(Icons.swap_horiz, color: purple, size: 30),
                ),
                Expanded(
                  child: languageDropdown(
                    value: targetLanguage,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        targetLanguage = value;
                        translatedText = '';
                        errorMessage = '';
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: purple.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: textController,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: 'Enter your text here...',
                        border: InputBorder.none,
                        hintStyle: TextStyle(
                          color: darkPurple.withOpacity(0.4),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: speakOriginalText,
                    icon: Icon(
                      Icons.volume_up_rounded,
                      color: purple,
                      size: 28,
                    ),
                    tooltip: 'Listen to original text',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Image Translator section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: purple.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    size: 35,
                    color: purple,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Translate from Image',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose a photo of a sign, menu or any written text from your device.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: darkPurple.withOpacity(0.7),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (selectedSample != null) ...[
                    Image.asset(
                      selectedSample!,
                      height: 160,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (selectedImage != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        selectedImage!,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isScanningImage || isLoading
                          ? null
                          : pickImageAndTranslate,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Choose Image & Translate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Try a Sample Image',
                    style: TextStyle(
                      color: darkPurple,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: sampleCard(
                          'assets/images/sample_plaque.jpg',
                          'Historical Plaque',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: sampleCard(
                          'assets/images/sample_menu.jpg',
                          'Richard Wagner Plaque',
                        ),
                      ),
                    ],
                  ),
                  if (isScanningImage) ...[
                    const SizedBox(height: 12),
                    CircularProgressIndicator(color: purple),
                    const SizedBox(height: 6),
                    Text(
                      'Reading selected image...',
                      style: TextStyle(color: darkPurple),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading || isScanningImage ? null : translateText,
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Translate',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 25),
            if (translatedText.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE4F0),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Translation',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: darkPurple,
                          ),
                        ),
                        IconButton(
                          onPressed: speakTranslatedText,
                          icon: Icon(
                            Icons.volume_up_rounded,
                            color: purple,
                            size: 28,
                          ),
                          tooltip: 'Listen to translation',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      translatedText,
                      textDirection: targetLanguage == 'ar'
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(fontSize: 18, color: darkPurple),
                    ),
                  ],
                ),
              ),
            if (errorMessage.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                errorMessage,
                style: const TextStyle(color: Colors.red, fontSize: 14),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget languageDropdown({
    required String value,
    required Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox(),
        items: const [
          DropdownMenuItem(value: 'en', child: Text('English')),
          DropdownMenuItem(value: 'it', child: Text('Italian')),
          DropdownMenuItem(value: 'ar', child: Text('Arabic')),
        ],
        onChanged: isLoading || isScanningImage ? null : onChanged,
      ),
    );
  }
}
