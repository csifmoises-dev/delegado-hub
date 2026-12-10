import '../census/census_official.dart';
// lib/features/groups/group_form_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../census/census_lists.dart';
import '../census/census_multi_field.dart';
import '../census/census_options.dart';
import '../census/census_person.dart';
import '../census/census_providers.dart';
import '../census/census_source.dart';
import 'group_members.dart';
import 'group_model.dart';
import 'groups_repository.dart';

class GroupFormPage extends ConsumerStatefulWidget {
  const GroupFormPage({super.key, this.group});

  final Group? group;

  @override
  ConsumerState<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends ConsumerState<GroupFormPage> {
  final _repo = GroupsRepository();
  late final _name = TextEditingController(text: widget.group?.name ?? '');
  late final _chatId = TextEditingController(
    text: widget.group?.telegramChatId ?? '',
  );
  late final _invite = TextEditingController(
    text: widget.group?.inviteLink ?? '',
  );
  late List<String> _areas = [...?widget.group?.areas];
  late List<String> _centers = [...?widget.group?.centers];
  late List<String> _categories = [...?widget.group?.categories];
  late List<String> _links = [...?widget.group?.links];
  Map<String, List<String>> _saved = {};
  bool _saving = false;

  CensusSource get _source => censusSources.first;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(censusProviderFor(_source).notifier).autoLoad(),
    );
    loadSavedLists(_source.sheetId).then((m) {
      if (mounted) setState(() => _saved = m);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _chatId.dispose();
    _invite.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falta el nombre del grupo.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _repo.save(
        Group(
          id: widget.group?.id ?? '',
          name: name,
          areas: _areas,
          centers: _centers,
          categories: _categories,
          links: _links,
          telegramChatId: _chatId.text.trim(),
          inviteLink: _invite.text.trim(),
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

  @override
  Widget build(BuildContext context) {
    final census = ref.watch(censusProviderFor(_source));
    final people = census.people;
    final centers = mergeOptions(
      optionsFor(people, CensusKeys.center),
      _saved[CensusKeys.center] ?? const [],
    );
    final categories = mergeOptions([
      ...optionsFor(people, CensusKeys.category),
      for (final p in people) ...p.secondary,
    ], (_saved[CensusKeys.category]?.isNotEmpty ?? false) ? _saved[CensusKeys.category]! : kCategoriasOficiales);
    final links = mergeOptions(
      optionsFor(people, CensusKeys.link),
      _saved[CensusKeys.link] ?? const [],
    );
    final preview = Group(
      id: '',
      name: '',
      areas: _areas,
      centers: _centers,
      categories: _categories,
      links: _links,
    );
    final count = membersOf(preview, people).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group == null ? 'Nuevo grupo' : 'Editar grupo'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nombre del grupo'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Entra en el grupo quien cumple todo lo marcado: ámbito, centro, '
            'vinculación y categoría (principal o secundaria). Dentro de cada '
            'campo vale cualquiera de los marcados. Lo que dejes vacío no filtra.',
          ),
          const SizedBox(height: 12),
          CensusMultiField(
            label: 'Ámbito (Hospitalaria / Primaria)',
            values: _areas,
            options: groupAreas,
            allowNew: false,
            onChanged: (v) => setState(() => _areas = v),
          ),
          const SizedBox(height: 12),
          CensusMultiField(
            label: 'Centros',
            values: _centers,
            options: centers,
            allowNew: false,
            onChanged: (v) => setState(() => _centers = v),
          ),
          const SizedBox(height: 12),
          CensusMultiField(
            label: 'Vinculación (Fijo, Interino, Desempleado...)',
            values: _links,
            options: links,
            allowNew: false,
            onChanged: (v) => setState(() => _links = v),
          ),
          const SizedBox(height: 12),
          CensusMultiField(
            label: 'Categorías',
            values: _categories,
            options: categories,
            allowNew: false,
            onChanged: (v) => setState(() => _categories = v),
          ),
          const SizedBox(height: 8),
          Text(
            people.isEmpty
                ? (census.loading
                      ? 'Cargando el censo...'
                      : 'No se pudo leer el censo: no hay opciones.')
                : 'Ahora mismo entrarían $count afiliados activos.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          const Text(
            'Canal de Telegram',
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
