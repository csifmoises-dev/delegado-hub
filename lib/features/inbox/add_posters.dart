// lib/features/inbox/add_posters.dart
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../settings/bot_token_store.dart';
import 'ocr_reader.dart';
import 'pending_repository.dart';
import 'share_importer.dart' show storageChatId;

const _maxPhoto = 10 * 1024 * 1024;
const _maxFile = 50 * 1024 * 1024;
const _maxOcr = 1500;

/// Elige carteles (JPG/PNG/PDF), los sube al canal almacén y los deja en pendientes.
Future<String> pickAndUploadPosters(String author) async {
  final token = (await BotTokenStore().read()).trim();
  if (token.isEmpty) return 'Falta el token del bot en Ajustes.';
  final picked = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
  );
  if (picked.isEmpty) return '';
  final repo = PendingRepository();
  var count = await repo.count();
  final dio = Dio();
  var saved = 0;
  var full = 0;
  final errors = <String>[];
  for (final f in picked) {
    if (count >= pendingMax) {
      full++;
      continue;
    }
    try {
      final bytes = await f.readAsBytes();
      if (bytes.length > _maxFile) throw 'Supera 50 MB';
      final low = f.name.toLowerCase();
      final isImage =
          low.endsWith('.jpg') || low.endsWith('.jpeg') || low.endsWith('.png');
      final photo = isImage && bytes.length <= _maxPhoto;
      var ocr = '';
      if (isImage) {
        ocr = (await readImageBytes(bytes)).replaceAll(RegExp(r'\s+'), ' ').trim();
        if (ocr.length > _maxOcr) ocr = ocr.substring(0, _maxOcr);
      }
      final form = FormData.fromMap({
        'chat_id': storageChatId,
        (photo ? 'photo' : 'document'): MultipartFile.fromBytes(
          bytes,
          filename: f.name,
        ),
      });
      final r = await dio.post(
        'https://api.telegram.org/bot$token/${photo ? "sendPhoto" : "sendDocument"}',
        data: form,
      );
      final res = r.data['result'] as Map;
      var fid = '';
      final ph = res['photo'];
      final dc = res['document'];
      if (ph is List && ph.isNotEmpty) {
        fid = ((ph.last as Map)['file_id'] as String?) ?? '';
      } else if (dc is Map) {
        fid = (dc['file_id'] as String?) ?? '';
      }
      await repo.addStored(
        chatId: ((res['chat'] as Map)['id'] as num).toInt(),
        messageId: (res['message_id'] as num).toInt(),
        text: '',
        fileLabel: photo ? 'Imagen' : f.name,
        author: author,
        ocrText: ocr,
        fileId: fid,
      );
      count++;
      saved++;
    } on DioException catch (e) {
      final body = e.response?.data;
      final d = body is Map ? body['description'] : null;
      errors.add('${f.name}: ${d is String ? "Telegram: $d" : "sin conexión"}');
    } catch (e) {
      errors.add('${f.name}: $e');
    }
  }
  final parts = <String>[];
  if (saved > 0) {
    parts.add('Añadidos $saved a pendientes ($count de $pendingMax).');
  }
  if (full > 0) parts.add('Lleno: $full sin guardar.');
  if (errors.isNotEmpty) parts.add('Errores: ${errors.join("; ")}');
  return parts.isEmpty ? 'No había nada que añadir.' : parts.join(' ');
}