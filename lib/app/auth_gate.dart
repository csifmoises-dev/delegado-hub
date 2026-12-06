import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/users/auth_providers.dart';
import '../features/users/login_page.dart';
import 'home_page.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    return auth.when(
      loading: () => const _Loading(),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (firebaseUser) {
        if (firebaseUser == null) return const LoginPage();
        final profile = ref.watch(currentUserProvider);
        return profile.when(
          loading: () => const _Loading(),
          error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
          data: (user) {
            if (user == null) return const _NoRole();
            return HomePage(user: user);
          },
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _NoRole extends ConsumerWidget {
  const _NoRole();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tu usuario no tiene rol asignado.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
