// lib/features/census/census_jubilados_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_filters.dart';
import 'census_form_page.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_source.dart';
import 'census_tile.dart';

bool esJubilado(CensusPerson p) {
  final c = p.get(CensusKeys.center).trim().toUpperCase();
  final e = (p.values['EMPRESA'] ?? '').toUpperCase();
  bool jub(String s) => s.contains('JUBILAD');
  return jub(c) ||
      jub(e) ||
      p.get(CensusKeys.bajaReason).trim().toUpperCase() == 'JUBILADO';
}

class CensusJubiladosPage extends ConsumerStatefulWidget {
  const CensusJubiladosPage({super.key});

  @override
  ConsumerState<CensusJubiladosPage> createState() =>
      _CensusJubiladosPageState();
}

class _CensusJubiladosPageState extends ConsumerState<CensusJubiladosPage> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    for (final s in censusSources) {
      Future.microtask(
        () => ref.read(censusProviderFor(s).notifier).autoLoad(),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _list(CensusSource src, String plural) {
    final st = ref.watch(censusProviderFor(src));
    if (st.loading) return const Center(child: CircularProgressIndicator());
    if (st.error != null) return Center(child: Text(st.error!));
    final all = [
      for (final p in st.people)
        if (esJubilado(p)) p,
    ];
    final res = applyFilters(all, _query, {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          _query.isEmpty
              ? '${all.length} $plural'
              : '${res.length} de ${all.length} $plural',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Expanded(
          child: res.isEmpty
              ? const Center(child: Text('Sin resultados'))
              : ListView.builder(
                  itemCount: res.length,
                  itemBuilder: (_, i) => CensusTile(
                    person: res[i],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CensusFormPage(person: res[i], source: src),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Jubilados'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            labelStyle: TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: 'AGS Sur de Sevilla'),
              Tab(text: 'Provincia de Sevilla'),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _ctrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre, DNI o teléfono',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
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
                  Expanded(
                    child: TabBarView(
                      children: [
                        _list(censusSources.first, 'jubilados del AGS Sur'),
                        _list(censusSources.last, 'jubilados de la provincia'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}