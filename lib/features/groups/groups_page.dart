// lib/features/groups/groups_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../contacts/contact_cleaner.dart';
import '../contacts/contact_model.dart';
import '../contacts/contacts_provider.dart';
import '../contacts/mappings_repository.dart';
import '../contacts/name_mappings.dart';
import 'group_form_page.dart';
import 'group_matcher.dart';
import 'group_model.dart';
import 'groups_repository.dart';

const _catNames = {
  catLabels: 'Etiqueta',
  catCenter: 'Centro',
  catPosition: 'Puesto',
  catContract: 'Situación',
};

String _summary(Group g) {
  final parts = <String>[];
  g.criteria.forEach((cat, values) {
    if (values.isEmpty) return;
    parts.add('${_catNames[cat] ?? cat}: ${values.join(' / ')}');
  });
  return parts.isEmpty ? 'Sin criterios' : parts.join('  ·  ');
}

class GroupsPage extends ConsumerStatefulWidget {
  const GroupsPage({super.key});

  @override
  ConsumerState<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends ConsumerState<GroupsPage> {
  final _repo = GroupsRepository();
  NameMappings _maps = NameMappings();

  @override
  void initState() {
    super.initState();
    _loadMaps();
  }

  Future<void> _loadMaps() async {
    try {
      final m = await MappingsRepository().load();
      if (mounted) setState(() => _maps = m);
    } catch (_) {}
  }

  void _open([Group? g]) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => GroupFormPage(group: g)));
  }

  Future<void> _confirmDelete(Group g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar grupo'),
        content: Text('¿Eliminar "${g.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok == true) await _repo.delete(g.id);
  }

  @override
  Widget build(BuildContext context) {
    final raw = ref.watch(rawContactsProvider);
    final List<Contact>? contacts = raw == null
        ? null
        : applyMappings(raw, _maps);
    return Scaffold(
      appBar: AppBar(title: const Text('Grupos')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nuevo grupo',
        onPressed: _open,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Group>>(
        stream: _repo.watchAll(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text('No se pudieron cargar los grupos.'),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final groups = snap.data!;
          if (groups.isEmpty) {
            return const Center(child: Text('Todavía no hay grupos.'));
          }
          return ListView(
            children: [
              if (contacts == null)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Para ver cuántos miembros tiene cada grupo, '
                    'elige el CSV en Importar contactos.',
                  ),
                ),
              for (final g in groups)
                ListTile(
                  title: Text(g.name),
                  subtitle: Text(_summary(g)),
                  onTap: () => _open(g),
                  leading: contacts == null
                      ? null
                      : CircleAvatar(
                          child: Text('${membersOf(g, contacts).length}'),
                        ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(g),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
