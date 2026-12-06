// lib/features/inbox/share_receiver.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SharedItem {
  const SharedItem({
    this.name = '',
    this.mime = '',
    this.path = '',
    this.size = 0,
    this.text = '',
    this.error = '',
  });

  final String name;
  final String mime;
  final String path;
  final int size;
  final String text;
  final String error;

  bool get isFile => path.isNotEmpty;
}

/// Recibe lo compartido desde otras apps (solo Android).
class ShareReceiver {
  static const _ch = MethodChannel('es.csif.delegado_hub/share');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void listen(VoidCallback onNew) {
    if (!supported) return;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'newShare') onNew();
      return null;
    });
  }

  static void stop() {
    if (supported) _ch.setMethodCallHandler(null);
  }

  static Future<List<SharedItem>> take() async {
    if (!supported) return [];
    try {
      final raw = await _ch.invokeListMethod<Object?>('getShared') ?? [];
      return [
        for (final m in raw)
          if (m is Map) _parse(m),
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> clear() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod<void>('clear');
    } catch (_) {}
  }

  static SharedItem _parse(Map m) {
    String s(String k) => (m[k] as String?) ?? '';
    return SharedItem(
      name: s('name'),
      mime: s('mime'),
      path: s('path'),
      size: (m['size'] as num?)?.toInt() ?? 0,
      text: s('text'),
      error: s('error'),
    );
  }
}