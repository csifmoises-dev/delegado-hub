// lib/features/groups/groups_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../census/census_person.dart';
import '../census/census_providers.dart';
import '../census/census_source.dart';
import 'auto_groups.dart';
import 'group_form_page.dart';
import 'group_members.dart';
import 'group_model.dart';
import 'group_sections.dart';

import 'package:flutter/services.dart';

import 'category_audit.dart';
import 'group_duplicates_report.dart';
import 'groups_pdf.dart';
import 'groups_repository.dart';
import 'link_channels_page.dart';
import 'ungrouped_tab.dart';

String _summary(Group g) {
  if (g.legacy) return 'Formato antiguo: Ã¡brelo y vuelve a guardarlo';
  if (g.coversAll) return 'Todos los afiliados activos';
  final parts = <String>[];
  if (g.areas.isNotEmpty) parts.add('Ãmbito: ${g.areas.join(" / ")}');
  if (g.centers.isNotEmpty) parts.add('Centros: ${g.centers.join(" / ")}');
  if (g.links.isNotEmpty) parts.add('VinculaciÃ³n: ${g.links.join(" / ")}');
  if (g.categories.isNotEmpty) {
    parts.add('CategorÃ­as: ${g.categories.join(" / ")}');
  }
  return parts.join('  Â·  ');
}

class GroupsPage extends ConsumerStatefulWidget {
  const GroupsPage({super.key});

  @override
  ConsumerState<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends ConsumerState<GroupsPage> {
  final _repo = GroupsRepository();
  bool _autoDone = false;

  @override
  void initState() {
    super.initState();
    final provider = censusProviderFor(censusSources.first);
    Future.microtask(() => ref.read(provider.notifier).autoLoad());
    ref.listenManual(provider, (_, next) {
      if (next.people.isNotEmpty) _autoCreate();
    }, fireImmediately: true);
  }

  void _toast(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  /// Crea los grupos que falten (solo puede el Master; el resto no hace nada).
  Future<void> _autoCreate() async {
    if (_autoDone) return;
    _autoDone = true;
    try {
      final people = ref.read(censusProviderFor(censusSources.first)).people;
      final existing = await _repo.watchAll().first;
      final missing = missingGroups(people, existing);
      if (missing.isEmpty) return;
      await _repo.saveMany(missing);
      _toast('Creados ${missing.length} grupos nuevos');
    } catch (_) {}
  }

  void _open([Group? g]) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => GroupFormPage(group: g)));
  }

  Future<void> _audit(List<CensusPerson> people) async {
    if (people.isEmpty) {
      _toast('Censo no cargado todavÃ­a.');
      return;
    }
    final groups = await _repo.watchAll().first;
    final text =
        "${await buildCategoryAudit(people, groups)}\n\n${buildDuplicatesReport(groups)}";
    await Clipboard.setData(ClipboardData(text: text));
    _toast('Informe copiado. Pulsa Ctrl+V en el chat.');
  }

  void _detect() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LinkChannelsPage()));
  }

  Future<void> _confirmDelete(Group g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar grupo'),
        content: Text('Â¿Eliminar "${g.name}"?'),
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
    final census = ref.watch(censusProviderFor(censusSources.first));
    final people = census.people;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Grupos'),
          actions: [
            IconButton(
              tooltip: 'Informe de categorÃ­as (copia al portapapeles)',
              icon: const Icon(Icons.fact_check),
              onPressed: () => _audit(people),
            ),
            IconButton(
              tooltip: 'Detectar canales de Telegram',
              icon: const Icon(Icons.link),
              onPressed: _detect,
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            labelStyle: TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: 'Grupos'),
              Tab(text: 'Sin grupo'),
            ],
          ),
        ),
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
            return TabBarView(
              children: [
                _groupsList(groups, people, census),
                UngroupedTab(people: people, groups: groups),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _groupsList(
    List<Group> groups,
    List<CensusPerson> people,
    CensusState census,
  ) {
    if (groups.isEmpty) {
      return const Center(
        child: Text('Todavía no hay grupos. Se crean al cargar el censo.'),
      );
    }

    final porSeccion = groupBySection(groups);

    String contador(List<Group> lista) {
      final n = lista.length;
      final grupos = n == 1 ? '1 grupo' : '$n grupos';
      if (people.isEmpty) return grupos;
      final total = lista.fold<int>(
        0,
        (suma, g) => suma + membersOf(g, people).length,
      );
      final personas = total == 1 ? '1 persona' : '$total personas';
      return '$grupos · $personas';
    }

    Widget tile(Group g) => ListTile(
          title: Text(g.name),
          subtitle: Text(
            g.telegramChatId.isEmpty
                ? '⚠ Falta canal  ·  ${_summary(g)}'
                : _summary(g),
          ),
          onTap: () => _open(g),
          leading: people.isEmpty
              ? null
              : CircleAvatar(child: Text('${membersOf(g, people).length}')),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(g),
          ),
        );

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: people.isEmpty
                  ? null
                  : () => exportGroupsPdf(groups, people),
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('PDF de grupos y miembros'),
            ),
          ),
        ),
        if (people.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              census.loading
                  ? 'Cargando el censo para contar miembros...'
                  : 'No se pudo leer el censo, no se cuentan miembros.',
            ),
          ),
        ExpansionTile(
          key: const PageStorageKey('todas-las-categorias'),
          initiallyExpanded: false,
          title: const Text(
            todasLasCategorias,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(contador(groups)),
          children: [for (final g in groups) tile(g)],
        ),
        for (final entrada in porSeccion.entries)
          ExpansionTile(
            key: PageStorageKey('seccion-${entrada.key}'),
            initiallyExpanded: false,
            title: Text(entrada.key),
            subtitle: Text(contador(entrada.value)),
            children: [for (final g in entrada.value) tile(g)],
          ),
      ],
    );
  }
}

