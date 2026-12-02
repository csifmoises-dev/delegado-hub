// lib/app/home_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/contacts/import_page.dart';
import '../features/groups/groups_page.dart';
import '../features/inbox/pending_page.dart';
import '../features/messages/compose_page.dart';
import '../features/messages/history_page.dart';
import '../features/settings/settings_page.dart';
import '../features/users/app_user.dart';
import '../features/users/auth_providers.dart';
import 'theme/app_colors.dart';
import 'theme/csif_logo.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CSIF · AGS Sur de Sevilla'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: Center(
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
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PendingPage(isMaster: user.isMaster, author: user.name),
                  ),
                ),
                icon: const Icon(Icons.inbox),
                label: const Text('Pendientes'),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ComposePage(author: user.name),
                  ),
                ),
                icon: const Icon(Icons.edit),
                label: const Text('Redactar'),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => HistoryPage()),
                ),
                icon: const Icon(Icons.history),
                label: const Text('Historial'),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GroupsPage()),
                ),
                icon: const Icon(Icons.groups),
                label: const Text('Grupos'),
              ),
              if (user.isMaster) ...[
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ImportPage()),
                  ),
                  icon: const Icon(Icons.contacts),
                  label: const Text('Importar contactos'),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  ),
                  icon: const Icon(Icons.settings),
                  label: const Text('Ajustes'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

