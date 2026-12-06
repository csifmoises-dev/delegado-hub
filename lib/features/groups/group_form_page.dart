// lib/features/groups/group_form_page.dart
import 'package:material_ui/material_ui.dart';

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

List<String> _splitCsv(String s) => s
    .split(',')
    .map((e) => e.trim().replaceFirst(RegExp(r'^#'), ''))
    .where((e) => e.isNotEmpty)
    .toList();

class GroupFormPage extends StatefulWidget {
  const GroupFormPage({super.key, this.group});

  final Group? group;

  @override
  State<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends State<GroupFormPage> {
  final _repo = GroupsRepository();
  late final TextEditingController _name;
  late final TextEditingController _chatId;
  late final TextEditingController _invite;
  late final TextEditingController _tags;
  late final TextEditingController _synonyms;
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
    _chatId = TextEditingController(text: g?.telegramChatId ?? '');
    _invite = TextEditingController(text: g?.inviteLink ?? '');
    _tags = TextEditingController(text: g?.tags.join(', ') ?? '');
    _synonyms = TextEditingController(text: g?.synonyms.join(', ') ?? '');
    _selected = {
      for (final k in _fields.keys) k: {...?g?.criteria[k]},
    };
    _loadOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    _chatId.dispose();
    _invite.dispose();
    _tags.dispose();
    _synonyms.dispose();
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
          _loadError =
              'No hay opciones guardadas. Ve a Importar contactos > '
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
      await _repo.save(
        Group(
          id: widget.group?.id ?? '',
          name: name,
          criteria: criteria,
          telegramChatId: _chatId.text.trim(),
          inviteLink: _invite.text.trim(),
          tags: _splitCsv(_tags.text),
          synonyms: _splitCsv(_synonyms.text),
        ),
      );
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
                  decoration: const InputDecoration(
                    labelText: 'Nombre del grupo',
                  ),
                ),
                const SizedBox(height: 16),
                if (_loadError != null)
                  Text(_loadError!, style: const TextStyle(color: Colors.red)),
                const Text(
                  'Dentro de una categoría vale cualquiera de los '
                  'marcados; entre categorías deben cumplirse todas.',
                ),
                const SizedBox(height: 8),
                for (final e in _fields.entries) _section(e.key, e.value),
                const SizedBox(height: 16),
                const Text(
                  'Detección en carteles',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _tags,
                  decoration: const InputDecoration(
                    labelText: 'Etiquetas de envío (separadas por comas)',
                    hintText: 'valme, tcae',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _synonyms,
                  decoration: const InputDecoration(
                    labelText: 'Sinónimos (separados por comas)',
                    hintText: 'técnico en salud, sanidad ambiental',
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Canal de Telegram (opcional por ahora)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _chatId,
                  decoration: const InputDecoration(
                    labelText: 'ID del canal (-100... o @canal)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _invite,
                  decoration: const InputDecoration(
                    labelText: 'Enlace de invitación (https://t.me/...)',
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Guardar'),
                ),
              ],
            ),
    );
  }
}
