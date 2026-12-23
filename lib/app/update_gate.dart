// lib/app/update_gate.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:ota_update/ota_update.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/census/save_alert.dart';
import '../features/census/save_queue.dart';
import 'build_info.dart';

const _androidVersionUrl = 'https://delegado-hub-csif.web.app/app_version.json';
const _checkEvery = Duration(minutes: 5);
const _reloadedKey = 'reloaded_for_build';

/// Avisa de que hay una version nueva (web y Android).
/// Web: barra con "Actualizar" y se recarga sola si ya hay version nueva al abrir.
/// Android: ventana al abrir o al volver; descarga el APK y abre el instalador.
class UpdateGate extends StatefulWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  Timer? _timer;
  int? _latest;
  String _apkUrl = '';
  bool _checking = false;
  bool _asked = false;
  bool _dialogOpen = false;
  DateTime _lastTouch = DateTime.now();
  DateTime _lastCheck = DateTime.fromMillisecondsSinceEpoch(0);
  late final DateTime _opened;

  bool get _enabled =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;
  bool get _hasUpdate => _latest != null && _latest! > kBuildNumber;

  bool _onKey(KeyEvent e) {
    _lastTouch = DateTime.now();
    return false;
  }

  @override
  void initState() {
    super.initState();
    if (!_enabled) return;
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    _opened = _lastTouch;
    _check().then((_) => _reloadOnStart());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_enabled) {
      WidgetsBinding.instance.removeObserver(this);
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _asked = false;
    _check();
  }

  Future<void> _tick() async {
    if (DateTime.now().difference(_lastCheck) >= _checkEvery) await _check();
  }

  // Solo al abrir, sin haber tocado nada y una vez por version (sin bucles).
  Future<void> _reloadOnStart() async {
    if (!kIsWeb || !mounted || !_hasUpdate || _lastTouch != _opened) return;
    try {
      const store = FlutterSecureStorage();
      if (await store.read(key: _reloadedKey) == '$_latest') return;
      await store.write(key: _reloadedKey, value: '$_latest');
      if (_lastTouch == _opened) _reload();
    } catch (_) {
      // Si el navegador no deja guardar, queda la barra.
    }
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    _lastCheck = DateTime.now();
    try {
      final base = kIsWeb
          ? Uri.parse('${Uri.base.origin}/app_version.json')
          : Uri.parse(_androidVersionUrl);
      final uri = base.replace(
        queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'},
      );
      final r = await http.get(uri).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final b = (j['build'] as num?)?.toInt();
      if (b == null || !mounted) return;
      setState(() {
        _latest = b;
        _apkUrl = '${j['apkUrl'] ?? ''}';
      });
      if (!kIsWeb) unawaited(_ask());
    } catch (_) {
      // Sin red o sin archivo de version: se ignora y se reintenta luego.
    } finally {
      _checking = false;
    }
  }

  Future<void> _ask() async {
    if (!_hasUpdate || _apkUrl.isEmpty || _asked || _dialogOpen) return;
    final nav = appNavigatorKey.currentState?.overlay?.context;
    if (nav == null) return;
    _asked = true;
    _dialogOpen = true;
    final yes = await showDialog<bool>(
      context: nav,
      barrierDismissible: false,
      builder: (dialog) => AlertDialog(
        title: const Text('Hay una nueva versi\u00f3n'),
        content: const Text('\u00bfDesea actualizar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('M\u00e1s tarde'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );
    final again = appNavigatorKey.currentState?.overlay?.context;
    if (yes == true && again != null && again.mounted) {
      await showDialog<void>(
        context: again,
        barrierDismissible: false,
        builder: (_) => _ApkDownload(url: _apkUrl),
      );
    }
    _dialogOpen = false;
  }

  void _reload() {
    unawaited(launchUrl(Uri.base.removeFragment(), webOnlyWindowName: '_self'));
  }

  // No recarga con cambios sin guardar.
  Future<void> _update() async {
    final fails = SaveQueue.instance.fails;
    await SaveQueue.instance.idle;
    if (SaveQueue.instance.fails == fails) _reload();
  }

  Widget _banner(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Icon(Icons.system_update, color: cs.onPrimary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Hay una versi\u00f3n nueva de la app.',
                  style: TextStyle(color: cs.onPrimary),
                ),
              ),
              TextButton(
                onPressed: _update,
                style: TextButton.styleFrom(foregroundColor: cs.onPrimary),
                child: const Text(
                  'Actualizar',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _lastTouch = DateTime.now(),
      onPointerMove: (_) => _lastTouch = DateTime.now(),
      onPointerSignal: (_) => _lastTouch = DateTime.now(),
      child: Column(
        children: [
          if (kIsWeb && _hasUpdate) _banner(context),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}

class _ApkDownload extends StatefulWidget {
  const _ApkDownload({required this.url});

  final String url;

  @override
  State<_ApkDownload> createState() => _ApkDownloadState();
}

class _ApkDownloadState extends State<_ApkDownload> {
  StreamSubscription<OtaEvent>? _sub;
  double? _progress;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // Enlace directo: Drive no muestra la pagina de aviso de archivo grande.
  String get _direct {
    final u = Uri.parse(widget.url);
    final id = u.queryParameters['id'];
    if (u.host != 'drive.google.com' || id == null) return widget.url;
    return Uri.https('drive.usercontent.google.com', '/download', {
      'id': id,
      'export': 'download',
      'confirm': 't',
    }).toString();
  }

  Future<void> _start() async {
    await SaveQueue.instance.idle;
    if (!mounted) return;
    try {
      _sub = OtaUpdate()
          .execute(_direct, destinationFilename: 'delegado_hub.apk')
          .listen(_onEvent, onError: (Object e) => _fail('$e'));
    } catch (e) {
      _fail('$e');
    }
  }

  void _onEvent(OtaEvent e) {
    if (!mounted) return;
    if (e.status == OtaStatus.DOWNLOADING) {
      final p = double.tryParse(e.value ?? '');
      setState(() => _progress = p == null ? null : p / 100);
    } else if (e.status == OtaStatus.INSTALLING) {
      Navigator.of(context).pop();
    } else if (e.status.name.endsWith('ERROR')) {
      _fail(
        e.status.name.startsWith('PERMISSION')
            ? 'Falta el permiso para instalar desde esta app.'
            : '${e.status.name} ${e.value ?? ''}',
      );
    }
  }

  void _fail(String text) {
    if (mounted) setState(() => _error = text);
  }

  @override
  Widget build(BuildContext context) {
    final failed = _error != null;
    return AlertDialog(
      title: Text(failed ? 'No se ha podido actualizar' : 'Descargando'),
      content: failed
          ? Text(_error!)
          : LinearProgressIndicator(value: _progress),
      actions: failed
          ? [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
              FilledButton(
                onPressed: () => launchUrl(
                  Uri.parse(widget.url),
                  mode: LaunchMode.externalApplication,
                ),
                child: const Text('Descargar desde Drive'),
              ),
            ]
          : null,
    );
  }
}