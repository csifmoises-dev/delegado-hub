// lib/app/home_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/census/census_page.dart';
import '../features/users/app_user.dart';
import '../features/users/auth_providers.dart';
import 'functions_page.dart';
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
                  MaterialPageRoute(builder: (_) => FunctionsPage(user: user)),
                ),
                icon: const Icon(Icons.apps),
                label: const Text('Funciones'),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CensusPage()),
                ),
                icon: const Icon(Icons.badge),
                label: const Text('Censo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
