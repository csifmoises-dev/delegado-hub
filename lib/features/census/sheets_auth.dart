// lib/features/census/sheets_auth.dart
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'census_config.dart';

const _storage = FlutterSecureStorage();
const _tokenKey = 'google_refresh_token';

Future<AuthClient> signInToGoogle() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
    throw StateError(
      'El acceso directo a Google solo funciona en Windows. '
      'En el móvil se usa el script del censo.',
    );
  }
  if (CensusConfig.clientSecret.isEmpty) {
    throw StateError('Falta GOOGLE_CLIENT_SECRET (archivo env.json).');
  }

  final id = ClientId(CensusConfig.clientId, CensusConfig.clientSecret);

  final saved = await _storage.read(key: _tokenKey);
  if (saved != null) {
    final creds = AccessCredentials(
      AccessToken('Bearer', '', DateTime.utc(2000)),
      saved,
      CensusConfig.scopes,
    );
    return autoRefreshingClient(id, creds, http.Client());
  }

  final client = await clientViaUserConsent(id, CensusConfig.scopes, (
    url,
  ) async {
    final uri = Uri.parse(url);
    final loginUri = uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        'login_hint': 'csifagsss@gmail.com',
      },
    );
    await launchUrl(loginUri, mode: LaunchMode.externalApplication);
  });

  final token = client.credentials.refreshToken;
  if (token != null) {
    await _storage.write(key: _tokenKey, value: token);
  }
  return client;
}

Future<void> signOutGoogle() async {
  await _storage.delete(key: _tokenKey);
}
