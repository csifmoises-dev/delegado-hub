// lib/app/functions_page.dart
import 'package:material_ui/material_ui.dart';

import '../features/contacts/import_page.dart';
import '../features/groups/groups_page.dart';
import '../features/inbox/pending_page.dart';
import '../features/messages/compose_page.dart';
import '../features/messages/history_page.dart';
import '../features/settings/settings_page.dart';
import '../features/users/app_user.dart';

class FunctionsPage extends StatelessWidget {
  const FunctionsPage({super.key, required this.user});

  final AppUser user;

  Widget _button(
    BuildContext context,
    IconData icon,
    String label,
    Widget page,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ElevatedButton.icon(
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Funciones')),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _button(
                context,
                Icons.inbox,
                'Pendientes',
                PendingPage(isMaster: user.isMaster, author: user.name),
              ),
              _button(
                context,
                Icons.edit,
                'Redactar',
                ComposePage(author: user.name),
              ),
              _button(context, Icons.history, 'Historial', HistoryPage()),
              _button(context, Icons.groups, 'Grupos', const GroupsPage()),
              if (user.isMaster) ...[
                _button(
                  context,
                  Icons.contacts,
                  'Importar contactos',
                  const ImportPage(),
                ),
                _button(
                  context,
                  Icons.settings,
                  'Ajustes',
                  const SettingsPage(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
