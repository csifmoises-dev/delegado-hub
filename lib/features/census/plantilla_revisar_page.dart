// lib/features/census/plantilla_revisar_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_form_page.dart';
import 'census_person.dart';
import 'census_proxy.dart';
import 'census_providers.dart';
import 'census_search.dart';
import 'census_source.dart';
import 'plantilla_pdf.dart';
import 'name_match.dart';
import 'plantilla_page.dart';

class RevisarCaso {
  const RevisarCaso(this.row, this.person, this.source, this.motivo);
  final PlantillaRow row;
  final CensusPerson person;
  final CensusSource source;
  final String motivo;
  String get key => '${row.off}:${row.d4}:${foldText(row.name)}';
}

const _motivos = [
  'Nombre dudoso, mismo DNI',
  'Afiliado por nombre probable',
];

String _dni(CensusPerson p) =>
    p.dni.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');

String _key(CensusPerson p) => _dni(p).isEmpty ? foldText(p.name) : _dni(p);

final plantillaRevisarProvider = FutureProvider<List<RevisarCaso>>((ref) async {
  final data = await ref.watch(plantillaProvider.future);
  final usados = {
    for (final it in data.items)
      if (it.person != null) _key(it.person!),
  };
  final porDni = <String, List<(CensusPerson, CensusSource)>>{};
  final vistos = <String>{};
  for (final s in [censusSources.first, censusSources.last]) {
    for (final p in ref.read(censusProviderFor(s)).people) {
      if (!p.isActive) continue;
      final k = _key(p);
      if (usados.contains(k) || !vistos.add(k)) continue;
      final d = _dni(p);
      if (d.length != 9) continue;
      for (final off in const [3, 4]) {
        final w = d.substring(off, off + 4);
        porDni.putIfAbsent('$off:$w', () => []).add((p, s));
      }
    }
  }

  final casos = <RevisarCaso>[];
  for (final it in data.items) {
    final r = it.row;
    if (data.decididas.contains(plantillaKey(r))) continue;
    NameLevel nivel(CensusPerson p) =>
        nameLevel(p.name, r.name, bRecortado: true);

    if (it.person != null) {
      if (nivel(it.person!) == NameLevel.probable) {
        casos.add(RevisarCaso(r, it.person!, it.source!, _motivos[1]));
      }
      continue;
    }

    for (final c in porDni['${r.off}:${r.d4}'] ?? const []) {
      if (nivel(c.$1) == NameLevel.dudoso && (c.$1.name.contains(',') || nameTokens(c.$1.name).intersection(nameTokens(r.name)).length >= 2)) {
        casos.add(RevisarCaso(r, c.$1, c.$2, _motivos[0]));
        break;
      }
    }
  }
  casos.sort((a, b) {
    final m = _motivos.indexOf(a.motivo).compareTo(_motivos.indexOf(b.motivo));
    return m != 0 ? m : a.row.name.compareTo(b.row.name);
  });
  return casos;
});
class PlantillaRevisarPage extends ConsumerStatefulWidget {
  const PlantillaRevisarPage({super.key});

  @override
  ConsumerState<PlantillaRevisarPage> createState() => _RevisarState();
}

class _RevisarState extends ConsumerState<PlantillaRevisarPage> {
  final _marcas = <String, bool>{};

  void _marcar(String k, bool v) => setState(() {
    if (_marcas[k] == v) {
      _marcas.remove(k);
    } else {
      _marcas[k] = v;
    }
  });

  Future<void> _confirmar(List<RevisarCaso> casos) async {
    final marcados = [
      for (final c in casos)
        if (_marcas.containsKey(c.key)) c,
    ];
    final si = marcados.where((c) => _marcas[c.key]!).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guardar decisiones'),
        content: Text(
          'Es afiliado: $si\nNo es afiliado: ${marcados.length - si}\n'
          'Sin marcar: ${casos.length - marcados.length}\n\n'
          'Se guardan en la hoja AGS Sur, con copia previa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _guardando = true);
    try {
      final avisos = await guardarRevisionProxy([
        for (final c in marcados)
          {
            'clave': c.key,
            'plantilla': c.row.name,
            'nombre': c.person.name,
            'dni': c.person.dni,
            'tel': c.person.phone,
            'censo': c.source.title,
            'decision': _marcas[c.key]! ? 'SI' : 'NO',
          },
      ]);
      if (!mounted) return;
      _marcas.clear();
      ref.invalidate(plantillaProvider);
      messenger.showSnackBar(SnackBar(content: Text(avisos.join(' '))));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo guardar: $e')),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  bool _guardando = false;

  Future<void> _pdf(List<RevisarCaso> l) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await exportPlantillaPdf(
        'Plantilla revisar',
        const ['Motivo', 'En la plantilla', 'DNI plantilla', 'En el censo', 'Censo', 'Afiliado'],
        [
          for (final c in l)
            [
              c.motivo,
              c.row.name,
              c.row.dni,
              c.person.name,
              c.source == censusSources.first ? 'AGS Sur' : 'Provincial',
              _marcas[c.key] == null ? '' : (_marcas[c.key]! ? 'SI' : 'NO'),
            ],
        ],
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo crear el PDF: $e')),
      );
    }
  }

  Widget _tarjeta(RevisarCaso c) {
    final estilo = Theme.of(context).textTheme;
    final censo = c.source == censusSources.first ? 'AGS Sur' : 'Provincial';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.motivo, style: estilo.labelMedium),
            const SizedBox(height: 8),
            Text('Plantilla', style: estilo.bodySmall),
            Text(c.row.name, style: estilo.titleMedium),
            Text('${c.row.dni}  ·  ${c.row.center}', style: estilo.bodySmall),
            const Divider(),
            Text('Censo $censo', style: estilo.bodySmall),
            Text(c.person.name, style: estilo.titleMedium),
            Text(c.person.dni, style: estilo.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Es afiliado'),
                  selected: _marcas[c.key] == true,
                  onSelected: (_) => _marcar(c.key, true),
                ),
                ChoiceChip(
                  label: const Text('No es afiliado'),
                  selected: _marcas[c.key] == false,
                  onSelected: (_) => _marcar(c.key, false),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.badge_outlined),
                  label: const Text('Ver ficha'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CensusFormPage(person: c.person, source: c.source),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(plantillaRevisarProvider);
    final casos = async.asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plantilla: revisar'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.done_all),
            label: const Text('Marcar todos'),
            onPressed: casos == null || casos.isEmpty
                ? null
                : () => setState(() {
                    for (final c in casos) {
                      _marcas.putIfAbsent(c.key, () => true);
                    }
                  }),
          ),
          IconButton(
            tooltip: 'Listado PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: casos == null || casos.isEmpty
                ? null
                : () => _pdf(casos),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
              data: (l) => l.isEmpty
                  ? const Center(child: Text('Nada que revisar'))
                  : ListView.builder(
                      itemCount: l.length,
                      itemBuilder: (_, i) => _tarjeta(l[i]),
                    ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: casos == null || casos.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: (_marcas.isEmpty || _guardando)
                      ? null
                      : () => _confirmar(casos),
                  child: Text('Confirmar (${_marcas.length})'),
                ),
              ),
            ),
    );
  }
}