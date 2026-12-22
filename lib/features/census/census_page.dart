// lib/features/census/census_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_bajas_gen.dart';
import 'census_filter_bar.dart';
import 'census_filters.dart';
import 'census_form_page.dart';
import 'census_new_page.dart';
import 'census_pdf.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_sort.dart';
import 'census_sort_menu.dart';
import 'census_source.dart';
import 'census_tile.dart';
import 'plantilla_faltan_page.dart';

class CensusPage extends ConsumerStatefulWidget {
  const CensusPage({super.key, required this.source});

  final CensusSource source;

  @override
  ConsumerState<CensusPage> createState() => _CensusPageState();
}

class _CensusPageState extends ConsumerState<CensusPage>
    with SingleTickerProviderStateMixin {
  final _ctrl = TextEditingController();
  late final TabController _tabs = TabController(length: 2, vsync: this);
  String _query = '';
  CensusFilters _filters = {};
  String _sort = CensusKeys.name;

  bool get _isAgsSur => widget.source.sheetId == censusSources.first.sheetId;
  bool _esActivoAgs(CensusPerson p) => !{
    'DESEMPLEADOS',
    'JUBILADOS',
  }.contains(p.get(CensusKeys.center).trim().toUpperCase());

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
    Future.microtask(
      () => ref.read(censusProviderFor(widget.source).notifier).autoLoad(),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _exportPdf(List<CensusPerson> people) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await exportCensusPdf(widget.source.title, people);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo crear el PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = censusProviderFor(widget.source);
    final s = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final filtering = _query.isNotEmpty || hasActiveFilters(_filters);
    final enBajasGen = !_isAgsSur && _tabs.index == 1;
    final bajasGen = enBajasGen
        ? (ref.watch(bajasGenProvider).value ?? const <CensusPerson>[])
        : const <CensusPerson>[];
    final scope = [
      for (final p in (enBajasGen ? bajasGen : s.people))
        if (!_isAgsSur ||
            (p.get(CensusKeys.center).trim().toUpperCase() != 'JUBILADOS' &&
                _esActivoAgs(p) == (_tabs.index == 0)))
          p,
    ];
    final results = sortPeople(applyFilters(scope, _query, _filters), _sort);
    final loaded = s.people.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.source.title),
        bottom: TabBar(
                controller: _tabs,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                tabs: const [
                  Tab(text: 'Activos'),
                  Tab(text: 'No activos'),
                ],
              ),
        actions: [
          if (_isAgsSur)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              icon: const Icon(Icons.person_search),
              label: const Text('No en Plantilla'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PlantillaFaltanPage()),
              ),
            ),
          IconButton(
            tooltip: filtering
                ? 'Listado PDF (${results.length} resultados)'
                : 'Listado PDF (todo el censo)',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: loaded ? () => _exportPdf(results) : null,
          ),
        ],
      ),
      floatingActionButton: (_isAgsSur && loaded)
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CensusNewPage(source: widget.source),
                ),
              ),
              icon: const Icon(Icons.person_add),
              label: const Text('Nuevo afiliado'),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: s.loading
                ? const CircularProgressIndicator()
                : loaded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _ctrl,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Buscar por nombre, DNI o teléfono',
                          isDense: true,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _ctrl.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide(color: cs.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      CensusFilterBar(
                        people: s.people,
                        filters: _filters,
                        onChanged: (f) => setState(() => _filters = f),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              filtering
                                  ? '${results.length} de ${scope.length} afiliados'
                                  : '${scope.length} afiliados',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          if (hasActiveFilters(_filters))
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () => setState(() => _filters = {}),
                              child: const Text('Borrar filtros'),
                            ),
                          CensusSortMenu(
                            value: _sort,
                            onChanged: (v) => setState(() => _sort = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: results.isEmpty
                            ? const Center(child: Text('Sin resultados'))
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 80),
                                itemCount: results.length,
                                itemBuilder: (_, i) => CensusTile(
                                  person: results[i],
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          (!_isAgsSur && _tabs.index == 1)
                                          ? CensusBajaGenPage(person: results[i])
                                          : CensusFormPage(
                                              person: results[i],
                                              source: widget.source,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.groups, size: 72, color: cs.primary),
                      const SizedBox(height: 12),
                      const Text('Carga el censo desde Google Drive'),
                      if (s.error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          s.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: cs.error),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: notifier.loadFromGoogle,
                        icon: const Icon(Icons.cloud_download),
                        label: const Text('Cargar desde Drive'),
                      ),
                      TextButton(
                        onPressed: notifier.pickAndLoad,
                        child: const Text('O cargar desde archivo'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
