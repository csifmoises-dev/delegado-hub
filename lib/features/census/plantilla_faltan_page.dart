// lib/features/census/plantilla_faltan_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_form_page.dart';
import 'census_pdf.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_search.dart';
import 'census_sort.dart';
import 'census_source.dart';
import 'census_tile.dart';
import 'plantilla_page.dart';

String _dni(String d) => d.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');

/// Activos del AGS Sur que no casan con ningún afiliado de la plantilla.
class PlantillaFaltanPage extends ConsumerWidget {
  const PlantillaFaltanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ags = censusSources.first;
    final plantilla = ref.watch(plantillaProvider);
    final people = ref.watch(censusProviderFor(ags)).people;
    final data = plantilla.asData?.value;

    var faltan = <CensusPerson>[];
    var activos = 0;
    if (data != null) {
      final dnis = <String>{};
      final nombres = <String>{};
      for (final it in data.items) {
        final p = it.person;
        if (p == null) continue;
        if (_dni(p.dni).isNotEmpty) dnis.add(_dni(p.dni));
        nombres.add(foldText(p.name));
      }
      final lista = <CensusPerson>[];
      for (final p in people) {
        final centro = p.get(CensusKeys.center).trim().toUpperCase();
        if (!p.isActive ||
            centro == 'DESEMPLEADOS' ||
            centro == 'JUBILADOS') {
          continue;
        }
        activos++;
        final esta =
            dnis.contains(_dni(p.dni)) || nombres.contains(foldText(p.name));
        if (!esta) lista.add(p);
      }
      faltan = sortPeople(lista, CensusKeys.name);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('AGS Sur no en Plantilla'),
        actions: [
          IconButton(
            tooltip: 'Listado PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: faltan.isEmpty
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await exportCensusPdf('AGS Sur no en Plantilla', faltan, ubicacion: true);
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(content: Text('No se pudo crear el PDF: $e')),
                      );
                    }
                  },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: plantilla.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Column(
                children: [
                  Text('$e'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(plantillaProvider),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
              data: (_) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${faltan.length} de $activos activos no están en la plantilla',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: faltan.length,
                      itemBuilder: (_, i) => CensusTile(
                        person: faltan[i],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CensusFormPage(person: faltan[i], source: ags),
                          ),
                        ),
                      ),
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