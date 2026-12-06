// lib/features/census/google_client_io.dart
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:googleapis/sheets/v4.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../core/security/google_config.dart';

const _scopes = [SheetsApi.spreadsheetsScope];
const _tokenKey = 'google_refresh_token';
const _store = FlutterSecureStorage();
final _clientId = ClientId(googleClientId, googleClientSecret);

Future<bool> hasGoogleSession() async =>
    (await _store.read(key: _tokenKey)) != null;

Future<void> signOutGoogle() => _store.delete(key: _tokenKey);

Future<AuthClient> googleClient() async {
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
