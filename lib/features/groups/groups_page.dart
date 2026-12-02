// lib/features/groups/groups_page.dart
import 'package:flutter/material.dart';
import '../contacts/name_mappings.dart';
import 'group_form_page.dart';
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

class GroupsPage extends StatelessWidget {
  GroupsPage({super.key});

  final _repo = GroupsRepository();

  void _open(BuildContext context, [Group? g]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GroupFormPage(group: g)),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Group g) async {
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
    return Scaffold(
      appBar: AppBar(title: const Text('Grupos')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nuevo grupo',
        onPressed: () => _open(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Group>>(
        stream: _repo.watchAll(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('No se pudieron cargar los grupos.'));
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
              for (final g in groups)
                ListTile(
                  title: Text(g.name),
                  subtitle: Text(_summary(g)),
                  onTap: () => _open(context, g),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(context, g),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}