import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:googleapis/sheets/v4.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../core/security/google_config.dart';
import 'census_person.dart';
import 'census_search.dart';

const _scopes = [SheetsApi.spreadsheetsScope];
const _tokenKey = 'google_refresh_token';
const _store = FlutterSecureStorage();
final _clientId = ClientId(googleClientId, googleClientSecret);

Future<bool> hasGoogleSession() async =>
    (await _store.read(key: _tokenKey)) != null;

Future<void> signOutGoogle() => _store.delete(key: _tokenKey);

Future<AuthClient> _client() async {
  final saved = await _store.read(key: _tokenKey);
  if (saved != null) {
    final creds = AccessCredentials(
      AccessToken('Bearer', '', DateTime.utc(2000)),
      saved,
      _scopes,
    );
    return autoRefreshingClient(_clientId, creds, http.Client());
  }
  final c = await clientViaUserConsent(
    _clientId,
    _scopes,
    (url) async {
      await Clipboard.setData(ClipboardData(text: url));
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    },
  );
  final rt = c.credentials.refreshToken;
  if (rt != null) await _store.write(key: _tokenKey, value: rt);
  return c;
}

Future<T> _withClient<T>(Future<T> Function(AuthClient) job) async {
  Future<T> once() async {
    final c = await _client();
    try {
      return await job(c);
    } finally {
      c.close();
    }
  }

  try {
    return await once();
  } on StateError {
    rethrow;
  } catch (_) {
    if (!await hasGoogleSession()) rethrow;
    await _store.delete(key: _tokenKey);
    return once();
  }
}

Future<List<List<Object?>>> fetchCensusRows(String sheetId) =>
    _withClient((c) async {
      final r = await SheetsApi(c).spreadsheets.values.get(sheetId, 'A:Z');
      return r.values ?? [];
    });

Future<void> saveCensusRow(
  String sheetId,
  CensusPerson p,
  Map<String, String> changes,
) =>
    _withClient((c) async {
      final api = SheetsApi(c);
      final rows =
          (await api.spreadsheets.values.get(sheetId, 'A:Z')).values ?? [];
      final h = rows.indexWhere(
        (r) => r.any((x) => foldText('$x') == 'dni'),
      );
      if (h < 0) throw StateError('No encuentro la cabecera del censo');
      final cols = <String, int>{};
      for (var j = 0; j < rows[h].length; j++) {
        cols[foldText('${rows[h][j]}').toUpperCase()] = j;
      }
      final dniCol = cols[CensusKeys.dni] ?? 0;
      String dniAt(int i) => i < rows.length && dniCol < rows[i].length
          ? '${rows[i][dniCol]}'.trim()
          : '';
      var target = (p.row > h && dniAt(p.row) == p.dni) ? p.row : -1;
      if (target < 0 && p.dni.isNotEmpty) {
        for (var i = h + 1; i < rows.length; i++) {
          if (dniAt(i) == p.dni) {
            target = i;
            break;
          }
        }
      }
      if (target < 0) {
        throw StateError('No encuentro a esta persona en la hoja. Recarga.');
      }
      final data = <ValueRange>[];
      changes.forEach((key, value) {
        final j = cols[key];
        if (j == null) return;
        data.add(
          ValueRange(
            range: '${String.fromCharCode(65 + j)}${target + 1}',
            values: [
              [value],
            ],
          ),
        );
      });
      if (data.isEmpty) throw StateError('Las columnas no existen en la hoja');
      await api.spreadsheets.values.batchUpdate(
        BatchUpdateValuesRequest(valueInputOption: 'USER_ENTERED', data: data),
        sheetId,
      );
    });
