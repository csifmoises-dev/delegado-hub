// lib/features/settings/bot_token_store.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BotTokenStore {
  static const _key = 'telegram_bot_token';
  final _storage = const FlutterSecureStorage();

  Future<String> read() async => (await _storage.read(key: _key)) ?? '';

  Future<void> save(String token) =>
      _storage.write(key: _key, value: token.trim());
}
