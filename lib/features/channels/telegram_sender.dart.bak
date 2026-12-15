// lib/features/channels/telegram_sender.dart
import 'package:dio/dio.dart';

import 'channel_sender.dart';

const telegramMaxText = 4096;
const telegramMaxCaption = 1024;
const telegramMaxFile = 50 * 1024 * 1024;
const _telegramMaxPhoto = 10 * 1024 * 1024;

class TelegramSender implements ChannelSender {
  TelegramSender(this._token, {Dio? dio}) : _dio = dio ?? Dio();

  final String _token;
  final Dio _dio;

  Future<SendResult> _call(String method, Object data) async {
    try {
      await _dio.post(
        'https://api.telegram.org/bot$_token/$method',
        data: data,
      );
      return const SendResult.ok();
    } on DioException catch (e) {
      final body = e.response?.data;
      final desc = body is Map ? body['description'] : null;
      return SendResult.fail(
        desc is String
            ? 'Telegram: $desc'
            : 'No se pudo conectar con Telegram.',
      );
    } catch (_) {
      return const SendResult.fail('Error inesperado al enviar.');
    }
  }

  Future<SendResult> _sendFile(String chat, Attachment file, String? caption) {
    final isPhoto = file.isImage && file.bytes.length <= _telegramMaxPhoto;
    final form = FormData.fromMap({
      'chat_id': chat,
      'caption': ?caption,
      (isPhoto ? 'photo' : 'document'): MultipartFile.fromBytes(
        file.bytes,
        filename: file.name,
      ),
    });
    return _call(isPhoto ? 'sendPhoto' : 'sendDocument', form);
  }

  @override
  Future<SendResult> send(OutgoingMessage message, String destination) async {
    final text = message.text.trim();
    final chat = destination.trim();
    final files = message.attachments;
    if (_token.isEmpty) return const SendResult.fail('Falta el token del bot.');
    if (chat.isEmpty) {
      return const SendResult.fail('El grupo no tiene canal de Telegram.');
    }
    if (text.length > telegramMaxText) {
      return SendResult.fail(
        'El texto supera $telegramMaxText caracteres (${text.length}).',
      );
    }
    if (files.isEmpty) {
      if (text.isEmpty) return const SendResult.fail('El mensaje está vacío.');
      return _call('sendMessage', {'chat_id': chat, 'text': text});
    }
    for (final f in files) {
      if (f.bytes.length > telegramMaxFile) {
        return SendResult.fail('${f.name} supera 50 MB.');
      }
    }
    final useCaption = text.isNotEmpty && text.length <= telegramMaxCaption;
    for (var i = 0; i < files.length; i++) {
      final caption = (i == 0 && useCaption) ? text : null;
      final r = await _sendFile(chat, files[i], caption);
      if (!r.ok) {
        return SendResult.fail('${files[i].name}: ${r.error}');
      }
    }
    if (text.isNotEmpty && !useCaption) {
      return _call('sendMessage', {'chat_id': chat, 'text': text});
    }
    return const SendResult.ok();
  }
}
