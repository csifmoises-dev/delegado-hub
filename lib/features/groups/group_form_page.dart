// lib/features/groups/group_form_page.dart
import 'package:flutter/material.dart';
import '../contacts/name_mappings.dart';
import '../contacts/options_repository.dart';
import 'group_model.dart';
import 'groups_repository.dart';

const _fields = {
  catLabels: 'Etiquetas',
  catCenter: 'Centros',
  catPosition: 'Puestos',
  catContract: 'Situaciones',
};

class GroupFormPage extends StatefulWidget {
  const GroupFormPage({super.key, this.group});

  final Group? group;

  @override
  State<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends State<GroupFormPage> {
  final _repo = GroupsRepository();
  late final TextEditingController _name;
  late final Map<String, Set<String>> _selected;
  Map<String, List<String>> _options = {};
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final g = widget.group;
    _name = TextEditingController(text: g?.name ?? '');
    _selected = {
      for (final k in _fields.keys) k: {...?g?.criteria[k]},
    };
    _loadOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final o = await OptionsRepository().load();
      if (!mounted) return;
      setState(() {
        _options = o;
        _loading = false;
        if (o.isEmpty) {
          _loadError = 'No hay opciones guardadas. Ve a Importar contactos > '
              'Elegir CSV > Guardar opciones para grupos.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'No se pudieron cargar las opciones.';
      });
    }
  }

  List<String> _valuesFor(String key) {
    final base = _options[key] ?? [];
    final extra = _selected[key]!.where((v) => !base.contains(v));
    return [...base, ...extra];
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final criteria = <String, List<String>>{
      for (final e in _selected.entries)
        if (e.value.isNotEmpty) e.key: e.value.toList(),
    };
    setState(() => _saving = true);
    try {
      await _repo.save(Group(
        id: widget.group?.id ?? '',
        name: name,
        criteria: criteria,
      ));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar el grupo.')),
      );
    }
  }

  Widget _section(String key, String label) {
    final sel = _selected[key]!;
    return Card(
      child: ExpansionTile(
        title: Text('$label (${sel.length})'),
        children: [
          for (final v in _valuesFor(key))
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: sel.contains(v),
              title: Text(v),
              onChanged: (on) => setState(() {
                if (on == true) {
                  sel.add(v);
                } else {
                  sel.remove(v);
                }
              }),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group == null ? 'Nuevo grupo' : 'Editar grupo'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _name,
                  decoration:
                      const InputDecoration(labelText: 'Nombre del grupo'),
                ),
                const SizedBox(height: 16),
                if (_loadError != null)
                  Text(_loadError!, style: const TextStyle(color: Colors.red)),
                const Text('Dentro de una categoría vale cualquiera de los '
                    'marcados; entre categorías deben cumplirse todas.'),
                const SizedBox(height: 8),
                for (final e in _fields.entries) _section(e.key, e.value),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Guardar'),
                ),
              ],
            ),
    );
  }
}