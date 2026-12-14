// lib/features/inbox/ocr_mlkit.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Ultimo error del OCR (para mostrarlo en pantalla al depurar).
String lastOcrError = '';

/// Script de PowerShell que usa el OCR integrado de Windows 11 (solo ASCII).
const _winScript = r'''
param($img, $out)
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Foundation, ContentType = WindowsRuntime]
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($op, $tipo) { $t = $asTask.MakeGenericMethod($tipo).Invoke($null, @($op)); $t.Wait(-1) | Out-Null; $t.Result }
$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if (-not $engine) { exit 1 }
$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($img)) ([Windows.Storage.StorageFile])
$stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
$dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
$bmp = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
$res = Await ($engine.RecognizeAsync($bmp)) ([Windows.Media.Ocr.OcrResult])
[IO.File]::WriteAllText($out, $res.Text, (New-Object System.Text.UTF8Encoding($false)))
''';

Future<String> _readWindows(String path) async {
  Directory? dir;
  try {
    dir = await Directory.systemTemp.createTemp('ocr_');
    final script = File('${dir.path}\\ocr.ps1');
    final out = File('${dir.path}\\out.txt');
    await script.writeAsString(_winScript);
    lastOcrError = '';
    final pr = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      script.path,
      '-img',
      path,
      '-out',
      out.path,
    ]).timeout(const Duration(seconds: 60));
    if (pr.exitCode != 0) {
      lastOcrError = 'salida ${pr.exitCode}: ${pr.stderr}';
    }
    if (!await out.exists()) {
      if (lastOcrError.isEmpty) lastOcrError = 'no se creo out.txt: ${pr.stderr}';
      return '';
    }
    final txt = await out.readAsString();
    if (txt.trim().isEmpty && lastOcrError.isEmpty) {
      lastOcrError = 'Windows no encontro texto en la imagen';
    }
    return txt;
  } catch (e) {
    lastOcrError = '$e';
    return '';
  } finally {
    try {
      await dir?.delete(recursive: true);
    } catch (_) {}
  }
}

/// Lee el texto de una imagen en el propio equipo (Android y Windows).
Future<String> readImageText(String path) async {
  if (Platform.isWindows) return _readWindows(path);
  if (!Platform.isAndroid) return '';
  final rec = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final r = await rec.processImage(InputImage.fromFilePath(path));
    return r.text;
  } catch (_) {
    return '';
  } finally {
    await rec.close();
  }
}

/// Igual que [readImageText], pero con los bytes de la imagen.
Future<String> readImageBytes(Uint8List bytes) async {
  if (!Platform.isWindows && !Platform.isAndroid) return '';
  Directory? dir;
  try {
    dir = await Directory.systemTemp.createTemp('ocr_img_');
    final f = File('${dir.path}${Platform.pathSeparator}cartel.jpg');
    await f.writeAsBytes(bytes);
    final r = await readImageText(f.path);
    if (r.trim().isEmpty && lastOcrError.isEmpty) {
      lastOcrError = 'imagen guardada (${bytes.length} B), OCR sin texto';
    }
    return r;
  } catch (_) {
    return '';
  } finally {
    try {
      await dir?.delete(recursive: true);
    } catch (_) {}
  }
}