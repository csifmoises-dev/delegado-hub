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

  /// file_id de lo enviado (para el historial): grande y miniatura.
  List<SentFile> _filesOf(Object? data, String label) {
    if (data is! Map) return const [];
    final res = data['result'];
    if (res is! Map) return const [];
    final ph = res['photo'];
    if (ph is List && ph.isNotEmpty) {
      String idAt(int i) => ((ph[i] as Map)['file_id'] as String?) ?? '';
      return [
        SentFile(
          id: idAt(ph.length - 1),
          thumb: idAt(ph.length > 1 ? 1 : 0),
          label: label,
        ),
      ];
    }
    final dc = res['document'];
    if (dc is Map) {
      return [
        SentFile(id: (dc['file_id'] as String?) ?? '', thumb: '', label: label),
      ];
    }
    return const [];
  }

  /// [data] se construye en cada intento (un FormData no se puede reutilizar).
  Future<SendResult> _call(
    String method,
    Object Function() data, {
    String label = '',
  }) async {
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final r = await _dio.post(
          'https://api.telegram.org/bot$_token/$method',
          data: data(),
        );
        return SendResult.ok(files: _filesOf(r.data, label));
      } on DioException catch (e) {
        final body = e.response?.data;
        if (e.response?.statusCode == 429 && attempt < 3) {
          final p = body is Map ? body['parameters'] : null;
          final wait = p is Map && p['retry_after'] is num
              ? (p['retry_after'] as num).toInt()
              : 5;
          await Future.delayed(Duration(seconds: wait.clamp(1, 60).toInt() + 1));
          continue;
        }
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
    return const SendResult.fail(
      'Telegram pide esperar demasiado (límite de envíos).',
    );
  }

  Future<SendResult> _sendFile(String chat, Attachment file, String? caption) {
    final isPhoto = file.isImage && file.bytes.length <= _telegramMaxPhoto;
    return _call(
      isPhoto ? 'sendPhoto' : 'sendDocument',
      () => FormData.fromMap({
        'chat_id': chat,
        'caption': ?caption,
        (isPhoto ? 'photo' : 'document'): MultipartFile.fromBytes(
          file.bytes,
          filename: file.name,
        ),
      }),
      label: file.name,
    );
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
      return _call('sendMessage', () => {'chat_id': chat, 'text': text});
    }
    for (final f in files) {
      if (f.bytes.length > telegramMaxFile) {
        return SendResult.fail('${f.name} supera 50 MB.');
      }
    }
    final useCaption = text.isNotEmpty && text.length <= telegramMaxCaption;
    final sent = <SentFile>[];
    for (var i = 0; i < files.length; i++) {
      final caption = (i == 0 && useCaption) ? text : null;
      final r = await _sendFile(chat, files[i], caption);
      if (!r.ok) {
        return SendResult.fail('${files[i].name}: ${r.error}');
      }
      sent.addAll(r.files);
    }
    if (text.isNotEmpty && !useCaption) {
      final r = await _call('sendMessage', () => {'chat_id': chat, 'text': text});
      return r.ok ? SendResult.ok(files: sent) : r;
    }
    return SendResult.ok(files: sent);
  }
}