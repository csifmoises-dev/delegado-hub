// lib/features/settings/bot_token_store.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BotTokenStore {
  static const _key = 'telegram_bot_token';
  static const _chatKey = 'telegram_test_chat';
  final _storage = const FlutterSecureStorage();

  // Respaldo en la nube: solo lo escribe el Master y lo leen Master y
  // Delegado (reglas de la coleccion settings).
  static DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('settings').doc('bot');

  /// Primero el almacen local; si esta vacio o ilegible, se recupera de
  /// Firestore y se vuelve a guardar en local.
  Future<String> read() async {
    var local = '';
    try {
      local = (await _storage.read(key: _key)) ?? '';
    } catch (_) {}
    if (local.isNotEmpty) return local;
    try {
      final s = await _doc.get();
      final t = ((s.data()?['telegramToken'] as String?) ?? '').trim();
      if (t.isNotEmpty) {
        try {
          await _storage.write(key: _key, value: t);
        } catch (_) {}
        return t;
      }
    } catch (_) {}
    return '';
  }

  /// Un token vacio nunca se guarda, para no machacar el bueno.
  Future<bool> save(String token) async {
    final t = token.trim();
    if (t.isEmpty) return false;
    await _storage.write(key: _key, value: t);
    return true;
  }

  /// Copia en la nube. False si no hay permiso (solo el Master escribe).
  Future<bool> saveCloud(String token) async {
    final t = token.trim();
    if (t.isEmpty) return false;
    try {
      await _doc.set({'telegramToken': t}, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> readChat() async => (await _storage.read(key: _chatKey)) ?? '';

  Future<void> saveChat(String chat) =>
      _storage.write(key: _chatKey, value: chat.trim());
}
