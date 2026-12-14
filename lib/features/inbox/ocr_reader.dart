// lib/features/inbox/ocr_reader.dart
export 'ocr_stub.dart'
    if (dart.library.io) 'ocr_mlkit.dart'
    if (dart.library.js_interop) 'ocr_web.dart';