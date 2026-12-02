// lib/features/inbox/telegram_forwarder.dart
import 'package:dio/dio.dart';
import '../channels/channel_sender.dart';

/// Copia un mensaje del chat con el bot a un canal, sin descargar archivos.
class TelegramForwarder {
  TelegramForwarder(this._token, {Dio? dio}) : _dio = dio ?? Dio();

  final String _token;
  final Dio _dio;

  Future<SendResult> copy({
    required int fromChatId,
    required int messageId,
    required String destination,
  }) async {
    try {
      await _dio.post('https://api.telegram.org/bot$_token/copyMessage', data: {
        'chat_id': destination.trim(),
        'from_chat_id': fromChatId,
        'message_id': messageId,
      });
      return const SendResult.ok();
    } on DioException catch (e) {
      final body = e.response?.data;
      final desc = body is Map ? body['description'] : null;
      return SendResult.fail(desc is String ? 'Telegram: $desc' : 'Sin conexión.');
    } catch (_) {
      return const SendResult.fail('Error inesperado al enviar.');
    }
  }

  /// Marca como leídos en Telegram todos los updates anteriores a [offset].
  Future<void> confirm(int offset) async {
    await _dio.get('https://api.telegram.org/bot$_token/getUpdates',
        queryParameters: {'offset': offset, 'timeout': 0});
  }
}
