// lib/features/census/census_desaf_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_desaf.dart';
import 'census_desaf_detail_page.dart';
import 'census_filters.dart';
import 'census_tile.dart';

class CensusDesafPage extends ConsumerStatefulWidget {
  const CensusDesafPage({super.key});

  @override
  ConsumerState<CensusDesafPage> createState() => _CensusDesafPageState();
}

class _CensusDesafPageState extends ConsumerState<CensusDesafPage> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final async = ref.watch(desafiliadosProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Desafiliados'),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(desafiliadosProvider),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text(
                  'No se pudo cargar: $e',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.error),
                ),
              ),
              data: (people) {
                final results = applyFilters(people, _query, {});
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _ctrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Buscar por nombre, apellidos o DNI',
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
                    const SizedBox(height: 8),
                    Text(
                      _query.isEmpty
                          ? '${people.length} desafiliados'
                          : '${results.length} de ${people.length} desafiliados',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: results.isEmpty
                          ? const Center(child: Text('Sin resultados'))
                          : ListView.builder(
                              itemCount: results.length,
                              itemBuilder: (_, i) => CensusTile(
                                person: results[i],
                                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CensusDesafDetailPage(person: results[i]))),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}