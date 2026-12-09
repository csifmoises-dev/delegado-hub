// lib/features/census/census_proxy.dart
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

const _url =
    'https://script.google.com/macros/s/AKfycbxe6YelenU5E24Vs5Ddj8u-hT3Xtd9sBiiIC3WIVlGwrCTIMc4Pdco3Hzdvs_3pLyJOKQ/exec';

const _limit = Duration(seconds: 60);

Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
  try {
    return await _once(body);
  } on DioException {
    try {
      return await _once(body);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final msg = e.message;
      throw StateError(
        'Sin conexión con el censo (${e.type.name}'
        '${code != null ? ', código $code' : ''}'
        '${msg != null ? ': $msg' : ''}).',
      );
    }
  }
}

Future<Map<String, dynamic>> _once(Map<String, dynamic> body) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken().timeout(
    _limit,
    onTimeout: () => throw StateError('Firebase no responde.'),
  );
  if (token == null) throw StateError('Sesion caducada. Vuelve a entrar.');
  final dio = Dio(
    BaseOptions(
      connectTimeout: _limit,
      sendTimeout: _limit,
      receiveTimeout: _limit,
    ),
  );
  bool ok(int? s) => s != null && s < 400;
  var r = await dio.post(
    _url,
    data: jsonEncode({...body, 'idToken': token}),
    options: Options(
      contentType: 'text/plain;charset=utf-8',
      responseType: ResponseType.plain,
      followRedirects: false,
      validateStatus: ok,
    ),
  );
  var hops = 0;
  while ([301, 302, 303].contains(r.statusCode) && hops < 3) {
    final loc = r.headers.value('location');
    if (loc == null) break;
    r = await dio.get(
      loc,
      options: Options(
        responseType: ResponseType.plain,
        followRedirects: false,
        validateStatus: ok,
      ),
    );
    hops++;
  }
  final raw = '${r.data}';
  if (!raw.trimLeft().startsWith('{')) {
    throw StateError(
      'El script no devolvió datos (revisa que la implementación '
      'tenga acceso para "Cualquier usuario").',
    );
  }
  final json = jsonDecode(raw) as Map<String, dynamic>;
  if (json['ok'] != true) throw StateError('${json['error']}');
  return json;
}

Future<List<List<Object?>>> fetchRowsProxy(String sheetId) async {
  final json = await _call({'action': 'read', 'sheetId': sheetId});
  final values = (json['values'] as List?) ?? [];
  return [for (final r in values) List<Object?>.from(r as List)];
}

/// Guarda las celdas y devuelve los avisos de contactos (duplicados, bajas...).
Future<List<String>> writeCellsProxy(
  String sheetId,
  Map<String, String> cells,
) async {
  final json = await _call({
    'action': 'write',
    'sheetId': sheetId,
    'changes': [
      for (final e in cells.entries) {'range': e.key, 'value': e.value},
    ],
  });
  return _avisos(json);
}

/// Listas cerradas (categoría, vinculación, centro) del censo AGS Sur.
Future<Map<String, List<String>>> fetchListsProxy(String sheetId) async {
  final json = await _call({'action': 'lists', 'sheetId': sheetId});
  return _listas(json);
}

/// Valores añadidos a mano (pestaña LISTAS del censo AGS Sur).
Future<Map<String, List<String>>> fetchSavedListsProxy(String sheetId) async {
  final json = await _call({'action': 'savedLists', 'sheetId': sheetId});
  return _listas(json);
}

/// Guarda un valor nuevo en la pestaña LISTAS.
Future<void> addValueProxy(String sheetId, String field, String value) async {
  await _call({
    'action': 'addValue',
    'sheetId': sheetId,
    'field': field,
    'value': value,
  });
}

/// Crea una persona nueva en AGS Sur y devuelve los avisos.
Future<List<String>> addPersonProxy(
  String sheetId,
  Map<String, String> fields,
) async {
  final json = await _call({
    'action': 'add',
    'sheetId': sheetId,
    'fields': fields,
  });
  return _avisos(json);
}

Map<String, List<String>> _listas(Map<String, dynamic> json) {
  final raw = (json['listas'] as Map?) ?? {};
  return {
    for (final e in raw.entries)
      '${e.key}': [for (final x in e.value as List) '$x'],
  };
}

List<String> _avisos(Map<String, dynamic> json) {
  final avisos = (json['avisos'] as List?) ?? [];
  return [for (final a in avisos) '$a'];
}
