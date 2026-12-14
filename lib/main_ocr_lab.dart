// lib/main_ocr_lab.dart
// APK de pruebas: lee carteles con varias variantes y envia un JSON al bot de pruebas.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/inbox/ocr_mlkit.dart';
import 'features/settings/bot_token_store.dart';

const _testChatId = '9268684557';

void main() => runApp(const MaterialApp(home: OcrLab()));

class OcrLab extends StatefulWidget {
  const OcrLab({super.key});
  @override
  State<OcrLab> createState() => _OcrLabState();
}

class _OcrLabState extends State<OcrLab> {
  String _log = 'Pulsa el boton y elige los carteles (JPG/PNG).';
  bool _busy = false;

  Future<Uint8List> _gray(Uint8List bytes, {required bool upscale}) async {
    final c0 = await ui.instantiateImageCodec(bytes);
    var img = (await c0.getNextFrame()).image;
    final w0 = img.width;
    final scale = upscale ? (2400 / w0).clamp(1.0, 3.0).toDouble() : 1.0;
    if (scale > 1.0) {
      final c1 = await ui.instantiateImageCodec(
        bytes,
        targetWidth: (w0 * scale).round(),
      );
      img = (await c1.getNextFrame()).image;
    }
    final w = img.width;
    final h = img.height;
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    final p = data!.buffer.asUint8List();
    final g = Uint8List(p.length ~/ 4);
    var mn = 255;
    var mx = 0;
    for (var i = 0, j = 0; i < p.length; i += 4, j++) {
      final v = (0.299 * p[i] + 0.587 * p[i + 1] + 0.114 * p[i + 2]).round();
      g[j] = v;
      if (v < mn) mn = v;
      if (v > mx) mx = v;
    }
    final r = (mx - mn) < 1 ? 1 : (mx - mn);
    for (var i = 0, j = 0; i < p.length; i += 4, j++) {
      final u = ((g[j] - mn) * 255 / r).round();
      p[i] = u;
      p[i + 1] = u;
      p[i + 2] = u;
      p[i + 3] = 255;
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(p, w, h, ui.PixelFormat.rgba8888, done.complete);
    final out = await (await done.future).toByteData(
      format: ui.ImageByteFormat.png,
    );
    return out!.buffer.asUint8List();
  }

  Future<String> _read(Uint8List bytes, String name) async {
    final dir = await Directory.systemTemp.createTemp('lab_');
    try {
      final f = File('${dir.path}${Platform.pathSeparator}$name');
      await f.writeAsBytes(bytes);
      final t = await readImageText(f.path);
      return t.replaceAll(RegExp(r'\s+'), ' ').trim();
    } finally {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> _run() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
      allowMultiple: true,
    );
    if (picked.isEmpty) return;
    setState(() {
      _busy = true;
      _log = 'Leyendo ${picked.length} carteles...';
    });
    final result = <Map<String, dynamic>>[];
    var n = 0;
    for (final f in picked) {
      n++;
      try {
        final bytes = await f.readAsBytes();
        final sw = Stopwatch()..start();
        final orig = await _read(bytes, 'orig.jpg');
        final gris = await _read(await _gray(bytes, upscale: true), 'g.png');
        final gsa = await _read(await _gray(bytes, upscale: false), 's.png');
        result.add({
          'file': f.name,
          'ms': sw.elapsedMilliseconds,
          'orig': orig,
          'gris': gris,
          'gris_sin_ampliar': gsa,
        });
      } catch (e) {
        result.add({'file': f.name, 'error': '$e'});
      }
      if (mounted) setState(() => _log = 'Leidos $n de ${picked.length}...');
    }
    final json = const JsonEncoder.withIndent(' ').convert(result);
    String sent;
    try {
      final token = (await BotTokenStore().read()).trim();
      if (token.isEmpty) throw 'sin token';
      final form = FormData.fromMap({
        'chat_id': _testChatId,
        'document': MultipartFile.fromBytes(
          utf8.encode(json),
          filename: 'ocr_carteles_android.json',
        ),
      });
      await Dio().post(
        'https://api.telegram.org/bot$token/sendDocument',
        data: form,
      );
      sent = 'JSON enviado al bot de pruebas (ocr_carteles_android.json).';
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: json));
      sent = 'No pude enviarlo ($e). JSON copiado al portapapeles.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _log = 'Hecho: ${result.length} carteles. $sent';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laboratorio OCR (Android)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton(
              onPressed: _busy ? null : _run,
              child: const Text('Elegir carteles y leer'),
            ),
            const SizedBox(height: 16),
            Text(_log),
          ],
        ),
      ),
    );
  }
}