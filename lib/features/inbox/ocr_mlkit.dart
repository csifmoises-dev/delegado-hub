// lib/features/inbox/ocr_mlkit.dart
import 'dart:io' show Platform;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Lee el texto de una imagen en el propio móvil (solo Android).
Future<String> readImageText(String path) async {
  if (!Platform.isAndroid) return '';
  final rec = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final r = await rec.processImage(InputImage.fromFilePath(path));
    return r.text;
  } catch (_) {
    return '';
  } finally {
    await rec.close();
  }
}