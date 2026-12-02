// lib/features/inbox/telegram_inbox.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'inbox_item.dart';

class TelegramInbox {
  TelegramInbox(this._token, {Dio? dio}) : _dio = dio ?? Dio();

  final String _token;
  final Dio _dio;

  /// Lee mensajes pendientes sin borrarlos (Telegram los guarda ~24 h).
  Future<List<InboxItem>> fetch() async {
    final r = await _dio.get(
      'https://api.telegram.org/bot$_token/getUpdates',
      queryParameters: {
        'timeout': 0,
        'allowed_updates': jsonEncode(['message']),
      },
    );
    final list = (r.data is Map ? r.data['result'] : null) as List? ?? [];
    return [
      for (final u in list)
        if (u is Map<String, dynamic>) ...[
          if (InboxItem.fromUpdate(u) != null) InboxItem.fromUpdate(u)!,
        ],
    ];
  }
}
