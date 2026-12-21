// lib/app/update_gate.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'build_info.dart';

const _androidVersionUrl = 'https://delegado-hub-csif.web.app/app_version.json';
const _checkEvery = Duration(minutes: 5);
const _idleReload = Duration(minutes: 10);

/// Avisa de que hay una versión nueva (web y Android).
/// Web: barra con "Actualizar" y recarga sola tras 10 minutos sin usar la app.
/// Android: barra con "Descargar" que abre el APK de Drive.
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
  DateTime _lastTouch = DateTime.now();
  DateTime _lastCheck = DateTime.fromMillisecondsSinceEpoch(0);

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
    _check();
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
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _tick() async {
    if (DateTime.now().difference(_lastCheck) >= _checkEvery) await _check();
    if (kIsWeb &&
        _hasUpdate &&
        DateTime.now().difference(_lastTouch) >= _idleReload) {
      _reload();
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
    } catch (_) {
      // Sin red o sin archivo de version: se ignora y se reintenta luego.
    } finally {
      _checking = false;
    }
  }

  void _reload() {
    unawaited(launchUrl(Uri.base.removeFragment(), webOnlyWindowName: '_self'));
  }

  void _update() {
    if (kIsWeb) {
      _reload();
    } else if (_apkUrl.isNotEmpty) {
      unawaited(
        launchUrl(Uri.parse(_apkUrl), mode: LaunchMode.externalApplication),
      );
    }
  }

  Widget _banner(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final canAct = kIsWeb || _apkUrl.isNotEmpty;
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
                  kIsWeb
                      ? 'Hay una versión nueva de la app.'
                      : 'Hay una versión nueva. Descárgala e instálala.',
                  style: TextStyle(color: cs.onPrimary),
                ),
              ),
              if (canAct)
                TextButton(
                  onPressed: _update,
                  style: TextButton.styleFrom(foregroundColor: cs.onPrimary),
                  child: Text(
                    kIsWeb ? 'Actualizar' : 'Descargar',
                    style: const TextStyle(fontWeight: FontWeight.w800),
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
          if (_hasUpdate) _banner(context),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}