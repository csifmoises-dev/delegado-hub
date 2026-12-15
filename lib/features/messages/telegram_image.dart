// lib/features/messages/telegram_image.dart
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/bot_token_store.dart';
import 'history_repository.dart';

/// Descarga imágenes de Telegram por file_id (caché en memoria).
class TelegramImages {
  static final _cache = <String, Uint8List>{};
  static final _loading = <String, Future<Uint8List?>>{};

  static Future<Uint8List?> load(String fileId) {
    if (fileId.isEmpty) return Future.value(null);
    final c = _cache[fileId];
    if (c != null) return Future.value(c);
    return _loading.putIfAbsent(
      fileId,
      () => _fetch(fileId).whenComplete(() => _loading.remove(fileId)),
    );
  }

  static Future<Uint8List?> _fetch(String fileId) async {
    try {
      final token = (await BotTokenStore().read()).trim();
      if (token.isEmpty) return null;
      final dio = Dio();
      final info = await dio.get(
        'https://api.telegram.org/bot$token/getFile',
        queryParameters: {'file_id': fileId},
      );
      final path = info.data['result']['file_path'] as String;
      final r = await dio.get<List<int>>(
        'https://api.telegram.org/file/bot$token/$path',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = Uint8List.fromList(r.data ?? []);
      if (bytes.isEmpty) return null;
      _cache[fileId] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }
}

/// Miniatura de un cartel enviado; al tocarla se abre a pantalla completa.
class TelegramThumb extends StatefulWidget {
  const TelegramThumb({super.key, required this.file, this.size = 72});

  final HistoryFile file;
  final double size;

  @override
  State<TelegramThumb> createState() => _TelegramThumbState();
}

class _TelegramThumbState extends State<TelegramThumb> {
  Future<Uint8List?>? _future;

  @override
  void initState() {
    super.initState();
    if (widget.file.thumb.isNotEmpty) {
      _future = TelegramImages.load(widget.file.thumb);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    if (_future == null) {
      return SizedBox(
        width: s,
        height: s,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.insert_drive_file),
            Text(
              widget.file.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
      );
    }
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PosterViewer(file: widget.file)),
      ),
      child: SizedBox(
        width: s,
        height: s,
        child: FutureBuilder<Uint8List?>(
          future: _future,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final b = snap.data;
            if (b == null) return const Icon(Icons.broken_image);
            return Image.memory(
              b,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
            );
          },
        ),
      ),
    );
  }
}

/// Cartel a pantalla completa, con zoom.
class PosterViewer extends StatelessWidget {
  const PosterViewer({super.key, required this.file});

  final HistoryFile file;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(file.label.isEmpty ? 'Cartel' : file.label)),
      body: FutureBuilder<Uint8List?>(
        future: TelegramImages.load(file.id),
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final b = snap.data;
          if (b == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No se pudo cargar la imagen. Comprueba el token del bot en Ajustes.',
                ),
              ),
            );
          }
          return InteractiveViewer(
            maxScale: 6,
            child: Center(child: Image.memory(b)),
          );
        },
      ),
    );
  }
}