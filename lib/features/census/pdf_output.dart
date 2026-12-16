// lib/features/census/pdf_output.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

/// Tema con fuente Unicode (tildes y eñes). Si falla la descarga, null.
Future<pw.ThemeData?> loadPdfTheme() async {
  try {
    final base = await PdfGoogleFonts.robotoRegular();
    final bold = await PdfGoogleFonts.robotoBold();
    return pw.ThemeData.withFont(base: base, bold: bold);
  } catch (_) {
    return null;
  }
}

/// Nombre de archivo válido a partir de un título.
String pdfFileName(String title) {
  var clean = title
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  clean = clean.replaceAll(RegExp(r'[. ]+$'), '');
  return '${clean.isEmpty ? "listado" : clean}.pdf';
}

/// En Windows guarda en Descargas y abre el PDF; en otras plataformas comparte.
Future<void> savePdf(Uint8List bytes, String name) async {
  final home = kIsWeb ? null : Platform.environment['USERPROFILE'];
  if (kIsWeb || !Platform.isWindows || home == null) {
    await Printing.sharePdf(bytes: bytes, filename: name);
    return;
  }
  final dir = '$home\\Downloads';
  final base = name.substring(0, name.length - 4);
  var path = '$dir\\$name';
  var n = 2;
  while (File(path).existsSync()) {
    path = '$dir\\$base ($n).pdf';
    n++;
  }
  await File(path).writeAsBytes(bytes);
  await launchUrl(Uri.file(path));
}