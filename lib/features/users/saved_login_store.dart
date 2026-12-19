// lib/features/users/saved_login_store.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SavedLogin {
  const SavedLogin(this.email, this.password, this.remember);

  final String email;
  final String password;
  final bool remember;

  bool get autoLogin => remember && email.isNotEmpty && password.isNotEmpty;
}

/// Correo y contraseña recordados en este equipo (almacén seguro del
/// sistema). En la web la contraseña no se guarda: la gestiona el navegador.
class SavedLoginStore {
  static const _e = 'login_email';
  static const _p = 'login_pass';
  static const _r = 'login_remember';
  final _s = const FlutterSecureStorage();

  Future<SavedLogin> read() async {
    try {
      final email = await _s.read(key: _e) ?? '';
      final pass = kIsWeb ? '' : (await _s.read(key: _p) ?? '');
      final r = await _s.read(key: _r);
      return SavedLogin(email, pass, r != '0');
    } catch (_) {
      return const SavedLogin('', '', true);
    }
  }

  Future<void> save(String email, String password) async {
    try {
      await _s.write(key: _e, value: email);
      await _s.write(key: _r, value: '1');
      if (kIsWeb) {
        await _s.delete(key: _p);
      } else {
        await _s.write(key: _p, value: password);
      }
    } catch (_) {}
  }

  /// El usuario desmarca "Recordar": se borra todo.
  Future<void> forget() async {
    try {
      await _s.delete(key: _e);
      await _s.delete(key: _p);
      await _s.write(key: _r, value: '0');
    } catch (_) {}
  }

  /// Cerrar sesion o contrasena que ya no vale: se conserva el correo.
  Future<void> clearPassword() async {
    try {
      await _s.delete(key: _p);
    } catch (_) {}
  }
}
