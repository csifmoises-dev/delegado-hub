// lib/features/inbox/share_importer.dart
import 'dart:async';

import 'package:dio/dio.dart';

import '../settings/bot_token_store.dart';
import 'auto_sender.dart';
import 'auto_settings.dart';
import 'ocr_reader.dart';
import 'pending_repository.dart';
import 'share_receiver.dart';

/// Canal privado de Telegram donde el bot guarda lo compartido.
const storageChatId = '-1005723615063';
const _maxPhoto = 10 * 1024 * 1024;
const _maxFile = 50 * 1024 * 1024;
const _maxCaption = 1024;
const _maxText = 4096;
const _maxOcr = 1500;

class _ShareError implements Exception {
  const _ShareError(this.message);
  final String message;
  @override
  String toString() => message;
}

typedef _Uploaded = ({
  int chat,
  int msg,
  String text,
  String label,
  String fileId,
  String ocr,
});

Future<_Uploaded> _upload(Dio dio, String token, SharedItem it) async {
  final base = 'https://api.telegram.org/bot$token';
  try {
    final Response<dynamic> r;
    var text = it.text.trim();
    var label = '';
    var ocr = '';
    if (!it.isFile) {
      if (text.isEmpty) throw const _ShareError('Mensaje vacío');
      if (text.length > _maxText) {
        throw const _ShareError('Texto de más de $_maxText caracteres');
      }
      r = await dio.post(
        '$base/sendMessage',
        data: {'chat_id': storageChatId, 'text': text},
      );
    } else {
      if (it.size > _maxFile) throw const _ShareError('Supera 50 MB');
      final isImage = it.mime == 'image/jpeg' || it.mime == 'image/png';
      final photo = isImage && it.size <= _maxPhoto;
      if (text.length > _maxCaption) text = text.substring(0, _maxCaption);
      label = photo ? 'Imagen' : it.name;
      if (isImage) {
        ocr = (await readImageText(it.path)).replaceAll(RegExp(r'\s+'), ' ');
        ocr = ocr.trim();
        if (ocr.length > _maxOcr) ocr = ocr.substring(0, _maxOcr);
      }
      final form = FormData.fromMap({
        'chat_id': storageChatId,
        if (text.isNotEmpty) 'caption': text,
        (photo ? 'photo' : 'document'): await MultipartFile.fromFile(
          it.path,
          filename: it.name,
        ),
      });
      r = await dio.post(
        '$base/${photo ? "sendPhoto" : "sendDocument"}',
        data: form,
      );
    }
    final res = r.data['result'] as Map;
    var fid = '';
    final ph = res['photo'];
    final dc = res['document'];
    if (ph is List && ph.isNotEmpty) {
      fid = ((ph.last as Map)['file_id'] as String?) ?? '';
    } else if (dc is Map) {
      fid = (dc['file_id'] as String?) ?? '';
    }
    return (
      chat: ((res['chat'] as Map)['id'] as num).toInt(),
      msg: (res['message_id'] as num).toInt(),
      text: text,
      label: label,
      ocr: ocr,
      fileId: fid,
    );
  } on DioException catch (e) {
    final body = e.response?.data;
    final d = body is Map ? body['description'] : null;
    throw _ShareError(
      d is String ? 'Telegram: $d' : 'Sin conexión con Telegram.',
    );
  }
}

/// Sube lo compartido al canal Almacén y lo guarda en pendientes.
Future<String> importShared(List<SharedItem> items, String author) async {
  final token = (await BotTokenStore().read()).trim();
  if (token.isEmpty) return 'Falta el token del bot en Ajustes.';
  final cfg = await AutoSettings.load();
  final repo = PendingRepository();
  var count = await repo.count();
  final dio = Dio();
  var saved = 0;
  var full = 0;
  final errors = <String>[];
  for (final it in items) {
    final name = it.name.isEmpty ? 'Texto' : it.name;
    if (it.error.isNotEmpty) {
      errors.add(it.error);
      continue;
    }
    if (count >= pendingMax) {
      full++;
      continue;
    }
    try {
      final u = await _upload(dio, token, it);
      await repo.addStored(
        chatId: u.chat,
        messageId: u.msg,
        text: u.text,
        fileLabel: u.label,
        author: author,
        ocrText: u.ocr,
        fileId: u.fileId,
        autoEligible: cfg.enabled,
      );
      count++;
      saved++;
    } catch (e) {
      errors.add('$name: $e');
    }
  }
  final parts = <String>[];
  if (saved > 0) {
    parts.add(
      '${saved == 1 ? 'Añadido 1' : 'Añadidos $saved'} a pendientes ($count de $pendingMax).',
    );
  }
  if (full > 0) {
    parts.add(
      'Lleno: $full sin guardar. Libera sitio y vuelve a compartirlos.',
    );
  }
  if (errors.isNotEmpty) parts.add('Errores: ${errors.join("; ")}');
  if (cfg.enabled && saved > 0) {
    unawaited(AutoSender.runDue(author, force: true));
    parts.add(
      'Envío automático en marcha: lo seguro se envía solo y lo dudoso queda en Pendientes.',
    );
  }
  return parts.isEmpty ? 'No había nada que añadir.' : parts.join(' ');
}
