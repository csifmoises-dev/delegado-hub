// lib/app/home_page.dart
import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../features/census/census_hub_page.dart';
import '../features/inbox/auto_sender.dart';
import '../features/inbox/share_importer.dart';
import '../features/inbox/share_receiver.dart';
import '../features/users/app_user.dart';
import '../features/users/auth_repository.dart';
import 'app_reload.dart';
import 'functions_page.dart';
import 'theme/app_colors.dart';
import 'theme/csif_logo.dart';

const _functionsEmails = {'csifmoises@gmail.com', 'csifagsss@gmail.com'};

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _busy = false;
  Timer? _autoTimer;

  bool get _canUseFunctions =>
      kDebugMode ||
      _functionsEmails.contains(widget.user.email.trim().toLowerCase());

  @override
  void initState() {
    super.initState();
    ShareReceiver.listen(_checkShared);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkShared();
      if (_canUseFunctions) {
        unawaited(AutoSender.runDue(widget.user.name, force: true));
      }
    });
    _autoTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_canUseFunctions) {
        unawaited(AutoSender.runDue(widget.user.name));
      }
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    ShareReceiver.stop();
    super.dispose();
  }

  Future<void> _checkShared() async {
    if (_busy || !ShareReceiver.supported) return;
    _busy = true;
    try {
      while (mounted) {
        final items = await ShareReceiver.take();
        if (items.isEmpty || !mounted) break;
        await _handle(items);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _handle(List<SharedItem> items) async {
    final messenger = ScaffoldMessenger.of(context);
    String msg;
    if (!_canUseFunctions) {
      msg = 'Tu cuenta no puede añadir pendientes.';
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Subiendo a pendientes...'),
          duration: Duration(minutes: 2),
        ),
      );
      try {
        msg = await importShared(items, widget.user.name);
      } catch (e) {
        msg = 'Error: $e';
      }
    }
    await ShareReceiver.clear();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 6)),
    );
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok == true) await AuthRepository().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSIF · AGS Sur de Sevilla'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => RestartScope.refresh(context),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: _confirmSignOut,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CsifLogo(size: 140),
                const SizedBox(height: 24),
                Text(
                  'Hola, ${user.name}',
                  style: const TextStyle(
                    color: AppColors.green,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(user.isMaster ? 'Rol: Master' : 'Rol: Delegado'),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _canUseFunctions
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FunctionsPage(user: user),
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.apps),
                  label: Text(
                    _canUseFunctions ? 'Difusión' : 'Difusión (restringido)',
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CensusHubPage()),
                  ),
                  icon: const Icon(Icons.badge),
                  label: const Text('Censo'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
