// lib/features/census/census_proxy.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

const _url =
    'https://script.google.com/macros/s/AKfycbxe6YelenU5E24Vs5Ddj8u-hT3Xtd9sBiiIC3WIVlGwrCTIMc4Pdco3Hzdvs_3pLyJOKQ/exec';

const _limit = Duration(minutes: 5);

class _Tiempo implements Exception {}

const _ocupado = 'otra operación en curso';
const _idempotentes = {'syncCenso', 'bajasGen'};

Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
  var ocupado = 0;
  var tiempos = 0;
  var red = 0;
  while (true) {
    try {
      return await _once(body);
    } on _Tiempo {
      // Google puede seguir ejecutando: solo se repiten pasos que no duplican.
      if (!_idempotentes.contains(body['action']) || ++tiempos > 2) {
        throw StateError('El censo tarda demasiado en responder (v7).');
      }
      await Future.delayed(const Duration(minutes: 1));
    } on StateError catch (e) {
      if (e.message.contains(_ocupado) && ++ocupado <= 6) {
        await Future.delayed(const Duration(seconds: 30));
        continue;
      }
      rethrow;
    } catch (e) {
      if (++red > 1) {
        throw StateError('Sin conexión con el censo (v7, ${e.runtimeType}).');
      }
    }
  }
}
Future<Map<String, dynamic>> _once(Map<String, dynamic> body) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (token == null) throw StateError('Sesion caducada. Vuelve a entrar.');
  // Sin cabeceras propias: así la petición es "simple" y el navegador
  // no pide comprobación CORS previa.
  var r = await http
      .post(Uri.parse(_url), body: jsonEncode({...body, 'idToken': token}))
      .timeout(
        _limit,
        onTimeout: () =>
            throw _Tiempo(),
      );
  // En Windows/Android la redirección de Apps Script (302) no se sigue sola
  // tras un POST: se lee la respuesta con GET en la dirección indicada.
  var saltos = 0;
  while ({301, 302, 303, 307, 308}.contains(r.statusCode) && saltos < 5) {
    final loc = r.headers['location'];
    if (loc == null || loc.isEmpty) break;
    r = await http
        .get(Uri.parse(loc))
        .timeout(
          _limit,
          onTimeout: () =>
              throw _Tiempo(),
        );
    saltos++;
  }
  final raw = utf8.decode(r.bodyBytes);
  if (!raw.trimLeft().startsWith('{')) {
    throw StateError(
      'El script no devolvió datos (v6, código ${r.statusCode}). '
      'Revisa que la implementación tenga acceso para "Cualquier usuario".',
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

/// Da de baja a una persona (FIN_CONTRATO, FUERA_AGS, DESAFILIADO u OTRA_PROVINCIA).
Future<List<String>> bajaPersonaProxy(
  String sheetId,
  String phone,
  String name,
  String tipo,
  String centro,
) async {
  final json = await _call({
    'action': 'baja',
    'sheetId': sheetId,
    'tel': phone,
    'name': name,
    'tipo': tipo,
    'centro': centro,
  });
  return _avisos(json);
}

/// Cambia a alguien de grupo dentro de DESAFILIADOS (DESAFILIADO u OTRA_PROVINCIA).
/// La provincia (opcional) viaja en el campo centro.
Future<List<String>> reclasificarPersonaProxy(
  String sheetId,
  String phone,
  String name,
  String tipo,
  String provincia,
) async {
  final json = await _call({
    'action': 'reclasificar',
    'sheetId': sheetId,
    'tel': phone,
    'name': name,
    'tipo': tipo,
    'centro': provincia,
  });
  return _avisos(json);
}

/// Pestaña BAJAS del Provincial (no afecta a AGS Sur, contactos ni agenda).
Future<List<List<Object?>>> fetchBajasGenRowsProxy(String sheetId) async {
  final json = await _call({'action': 'readBajasGen', 'sheetId': sheetId});
  final values = (json['values'] as List?) ?? [];
  return [for (final r in values) List<Object?>.from(r as List)];
}

Future<List<String>> recuperarBajaGenProxy(
  String sheetId,
  String dni,
  String phone,
  String name,
) async {
  final json = await _call({
    'action': 'recuperarBajaGen',
    'sheetId': sheetId,
    'dni': dni,
    'tel': phone,
    'name': name,
  });
  return _avisos(json);
}

/// Sincronizar censo: un paso del script (altasAgs, jubAgs, altasProv, dni).
/// simular = true no escribe nada. copia = false evita repetir la copia en lotes.
Future<({List<String> avisos, List<String> revisar})> syncCensoProxy(
  String sheetId,
  String paso,
  List<Map<String, String>> lista, {
  required bool simular,
  bool copia = true,
}) async {
  final json = await _call({
    'action': 'syncCenso',
    'sheetId': sheetId,
    'paso': paso,
    'lista': lista,
    'simular': simular,
    'copia': copia,
  });
  final rev = (json['revisar'] as List?) ?? [];
  return (avisos: _avisos(json), revisar: [for (final r in rev) '$r']);
}
Future<List<String>> bajasGenProxy(
  String sheetId,
  List<Map<String, String>> lista, {
  bool simular = true,
}) async {
  final json = await _call({
    'action': 'bajasGen',
    'sheetId': sheetId,
    'lista': lista,
    'simular': simular,
  });
  return _avisos(json);
}

/// Lee la pestaña DESAFILIADOS del censo AGS Sur.
Future<List<List<Object?>>> fetchDesafRowsProxy(String sheetId) async {
  final json = await _call({'action': 'readDesaf', 'sheetId': sheetId});
  final values = (json['values'] as List?) ?? [];
  return [for (final r in values) List<Object?>.from(r as List)];
}

/// Recupera a un desafiliado. El centro vacío conserva el que tenía.
Future<List<String>> recuperarPersonaProxy(
  String sheetId,
  String phone,
  String name,
  String centro,
) async {
  final json = await _call({
    'action': 'recuperar',
    'sheetId': sheetId,
    'tel': phone,
    'name': name,
    'centro': centro,
  });
  return _avisos(json);
}

List<String> _avisos(Map<String, dynamic> json) {
  final avisos = (json['avisos'] as List?) ?? [];
  return [for (final a in avisos) '$a'];
}

/// Elimina a una persona del censo AGS Sur (y de contactos y agenda).
Future<List<String>> deletePersonProxy(
  String sheetId,
  int row,
  String dni,
  String phone,
  String name,
) async {
  final json = await _call({
    'action': 'eliminarTodo',
    'sheetId': sheetId,
    'row': row,
    'dni': dni,
    'tel': phone,
    'name': name,
  });
  return _avisos(json);
}

/// Archivos (Excel y Google Sheets) de una carpeta de Drive: censo o traslados.
Future<List<Map<String, String>>> fetchCarpetaProxy(String carpeta) async {
  final json = await _call({'action': 'carpetaLista', 'carpeta': carpeta});
  final files = (json['files'] as List?) ?? [];
  return [
    for (final f in files)
      {for (final e in (f as Map).entries) '${e.key}': '${e.value}'},
  ];
}

/// Descarga un archivo de esa carpeta como .xlsx (los Google Sheets se exportan).
Future<Uint8List> fetchArchivoProxy(String carpeta, String fileId) async {
  final json = await _call({
    'action': 'carpetaArchivo',
    'carpeta': carpeta,
    'fileId': fileId,
  });
  return base64Decode('${json['data']}');
}

/// Decisiones guardadas de la pantalla Revisar (pestana REVISION PLANTILLA).
Future<List<List<String>>> fetchRevisionProxy() async {
  final json = await _call({'action': 'revisionPlantilla'});
  final values = (json['values'] as List?) ?? [];
  return [
    for (final r in values) [for (final c in r as List) '$c'],
  ];
}

Future<List<String>> guardarRevisionProxy(
  List<Map<String, String>> lista,
) async {
  final json = await _call({
    'action': 'guardarRevision',
    'lista': lista,
    'simular': false,
  });
  return _avisos(json);
}


/// Pasa al AGS Sur (o reactiva) a afiliados que están en la plantilla.
Future<({List<String> avisos, List<String> revisar})> activarAgsProxy(
  List<Map<String, String>> lista, {
  required bool simular,
}) async {
  final json = await _call({
    'action': 'activarAgs',
    'lista': lista,
    'simular': simular,
  });
  final rev = (json['revisar'] as List?) ?? [];
  return (avisos: _avisos(json), revisar: [for (final r in rev) '$r']);
}

/// Hoja base de la plantilla: la referencia con la que se compara.
Future<({String name, String updated, Uint8List bytes})>
fetchPlantillaBaseProxy() async {
  final json = await _call({'action': 'plantillaBase'});
  return (
    name: '${json['name']}',
    updated: '${json['updated']}',
    bytes: base64Decode('${json['data']}'),
  );
}

/// Sobrescribe la hoja base con un archivo de la carpeta de la plantilla.
Future<void> actualizarPlantillaProxy(String fileId) async {
  await _call({
    'action': 'actualizarPlantilla',
    'fileId': fileId,
    'simular': false,
  });
}

/// Marca un listado de Drive como sincronizado.
Future<void> marcaSyncProxy(String id, String updated, int pendientes) async {
  await _call({
    'action': 'marcaSync',
    'fileId': id,
    'updated': updated,
    'pendientes': pendientes,
  });
}

/// Listados ya sincronizados (id de archivo -> fecha y pendientes).
Future<Map<String, Map<String, dynamic>>> fetchMarcasProxy() async {
  final json = await _call({'action': 'marcasSync'});
  final m = (json['marcas'] as Map?) ?? {};
  return {
    for (final e in m.entries)
      '${e.key}': Map<String, dynamic>.from(e.value as Map),
  };
}