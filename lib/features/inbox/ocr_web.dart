// lib/features/inbox/ocr_web.dart
import 'dart:js_interop';
import 'dart:typed_data';

@JS('csifOcrRead')
external JSPromise<JSString> _csifOcrRead(JSUint8Array bytes);

/// Ultimo error del OCR (para mostrarlo en pantalla al depurar).
String lastOcrError = '';

Future<String> readImageText(String path) async => '';

/// OCR en el navegador (Tesseract.js, lectura en gris).
Future<String> readImageBytes(Uint8List bytes) async {
  try {
    lastOcrError = '';
    final r = await _csifOcrRead(bytes.toJS).toDart;
    final txt = r.toDart;
    if (txt.trim().isEmpty) lastOcrError = 'OCR web sin texto';
    return txt;
  } catch (e) {
    lastOcrError = '$e';
    return '';
  }
}