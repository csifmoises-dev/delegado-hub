// lib/app/app_reload.dart
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/census/save_queue.dart';

/// Permite volver a cargar todo sin cerrar sesion.
/// Web: recarga la pagina. Android y Windows: vacia lo cargado en memoria.
class RestartScope extends StatefulWidget {
  const RestartScope({super.key, required this.child});

  final Widget child;

  static Future<void> refresh(BuildContext context) async {
    final scope = context.findAncestorStateOfType<_RestartScopeState>();
    final fails = SaveQueue.instance.fails;
    await SaveQueue.instance.idle;
    // Si algo ha fallado no se recarga, para no perder el aviso.
    if (SaveQueue.instance.fails != fails) return;
    if (kIsWeb) {
      unawaited(
        launchUrl(Uri.base.removeFragment(), webOnlyWindowName: '_self'),
      );
      return;
    }
    scope?.restart();
  }

  @override
  State<RestartScope> createState() => _RestartScopeState();
}

class _RestartScopeState extends State<RestartScope> {
  int _round = 0;
  bool _off = false;

  // Un fotograma en blanco: lo viejo se cierra antes de crear lo nuevo.
  void restart() {
    if (_off) return;
    setState(() => _off = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _off = false;
        _round++;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_off) return const ColoredBox(color: Color(0xFFFFFFFF));
    return ProviderScope(key: ValueKey(_round), child: widget.child);
  }
}