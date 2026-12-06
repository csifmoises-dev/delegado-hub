// lib/features/settings/bot_token_store.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BotTokenStore {
  static const _key = 'telegram_bot_token';
  static const _chatKey = 'telegram_test_chat';
  final _storage = const FlutterSecureStorage();

  Future<String> read() async => (await _storage.read(key: _key)) ?? '';

  /// Un token vacío nunca se guarda, para no machacar el bueno.
  Future<bool> save(String token) async {
    final t = token.trim();
    if (t.isEmpty) return false;
    await _storage.write(key: _key, value: t);
    return true;
  }

  Future<String> readChat() async => (await _storage.read(key: _chatKey)) ?? '';

  Future<void> saveChat(String chat) =>
      _storage.write(key: _chatKey, value: chat.trim());
}
