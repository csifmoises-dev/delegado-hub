// lib/features/census/google_client_web.dart
import 'package:googleapis_auth/googleapis_auth.dart';

// En web el censo va por census_proxy.dart (Apps Script), sin login de Google.
Future<bool> hasGoogleSession() async => true;

Future<void> signOutGoogle() async {}

Future<AuthClient> googleClient() async =>
    throw UnsupportedError('En web se usa census_proxy.dart');
