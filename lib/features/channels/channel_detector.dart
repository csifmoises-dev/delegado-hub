// lib/features/channels/channel_detector.dart
import 'dart:convert';

import 'package:dio/dio.dart';

class DetectedChannel {
  const DetectedChannel({required this.id, required this.title});

  final String id;
  final String title;
}

class ChannelDetector {
  ChannelDetector(this._token, {Dio? dio}) : _dio = dio ?? Dio();

  final String _token;
  final Dio _dio;

  /// Canales vistos en las últimas actualizaciones del bot (sin borrarlas).
  Future<List<DetectedChannel>> fetch() async {
    final r = await _dio.get(
      'https://api.telegram.org/bot$_token/getUpdates',
      queryParameters: {
        'timeout': 0,
        'allowed_updates': jsonEncode(['channel_post', 'my_chat_member']),
      },
    );
    final list = (r.data is Map ? r.data['result'] : null) as List? ?? [];
    final found = <String, DetectedChannel>{};
    for (final u in list) {
      if (u is! Map) continue;
      final src = u['channel_post'] ?? u['my_chat_member'];
      final chat = src is Map ? src['chat'] : null;
      if (chat is! Map || chat['type'] != 'channel') continue;
      final id = '${chat['id']}';
      final title = (chat['title'] as String?) ?? id;
      found[id] = DetectedChannel(id: id, title: title);
    }
    return found.values.toList();
  }
}
