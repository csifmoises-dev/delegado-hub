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
import 'plantilla_pasar.dart';
import 'plantilla_centros.dart';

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
  bool _guardando = false;

  String _censo(CensusSource s) =>
      s == censusSources.first ? 'AGS Sur' : 'Provincial';

  Future<void> _confirmar(
    List<RevisarCaso> casos,
    List<PorPasar> pasar,
  ) async {
    final decisiones = [
      for (final c in casos)
        if (_marcas.containsKey(c.key))
          (c.key, c.row, c.person, c.source, _marcas[c.key]!),
      for (final x in pasar)
        if (_marcas[x.key] == false)
          (x.key, x.row, x.person, x.source, false),
    ];
    final messenger = ScaffoldMessenger.of(context);
    final elegidos = {
      for (final e in _marcas.entries)
        if (e.value) e.key,
    };
    if (decisiones.isNotEmpty) {
      final si = decisiones.where((d) => d.$5).length;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Guardar decisiones'),
          content: Text(
            'Es afiliado: $si\nNo es afiliado: ${decisiones.length - si}\n\n'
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
    }
    setState(() => _guardando = true);
    try {
      if (decisiones.isNotEmpty) {
        await guardarRevisionProxy([
          for (final d in decisiones)
            {
              'clave': d.$1,
              'plantilla': d.$2.name,
              'nombre': d.$3.name,
              'dni': d.$3.dni,
              'tel': d.$3.phone,
              'censo': d.$4.title,
              'decision': d.$5 ? 'SI' : 'NO',
            },
        ]);
        if (!mounted) return;
        _marcas.removeWhere((k, v) => !v);
        ref.invalidate(plantillaProvider);
      }
      final data = await ref.read(plantillaProvider.future);
      final pendientes = await ref.read(plantillaRevisarProvider.future);
      if (!mounted) return;
      final lista = porPasar(
        data,
        ref.read(censusProviderFor(censusSources.first)).people,
        {for (final c in pendientes) c.key},
      ).where((x) => elegidos.contains(x.key)).toList();
      if (lista.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No hay marcados para pasar al AGS Sur.')),
        );
        return;
      }
      final escrito = await pasarAlAgs(context, [
        for (final x in lista) x.envio,
      ]);
      if (escrito && mounted) {
        _marcas.clear();
        for (final s in censusSources) {
          ref.read(censusProviderFor(s).notifier).loadFromGoogle();
        }
        ref.invalidate(plantillaProvider);
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo completar: $e')),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _pdf(List<RevisarCaso> casos, List<PorPasar> pasar) async {
    final messenger = ScaffoldMessenger.of(context);
    List<String> fila(
      String motivo,
      PlantillaRow row,
      CensusPerson p,
      CensusSource s,
      bool? marca,
    ) => [
      motivo,
      row.name,
      row.dni,
      centroNuestro(row.center),
      p.name,
      _censo(s),
      p.get(CensusKeys.center),
      marca == null ? '' : (marca ? 'SI' : 'NO'),
    ];
    try {
      await exportPlantillaPdf(
        'Plantilla revisar',
        const [
          'Motivo',
          'En la plantilla',
          'DNI',
          'Centro plantilla',
          'En el censo',
          'Censo',
          'Centro actual',
          'Afiliado',
        ],
        [
          for (final c in casos)
            fila(c.motivo, c.row, c.person, c.source, _marcas[c.key]),
          for (final x in pasar)
            fila(x.estado, x.row, x.person, x.source, _marcas[x.key]),
        ],
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo crear el PDF: $e')),
      );
    }
  }

  Widget _tarjeta({
    required String motivo,
    required PlantillaRow row,
    required CensusPerson person,
    required CensusSource source,
    required bool? marca,
    required VoidCallback onSi,
    required VoidCallback onNo,
  }) {
    final estilo = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(motivo, style: estilo.labelMedium),
            const SizedBox(height: 8),
            Text('Plantilla', style: estilo.bodySmall),
            Text(row.name, style: estilo.titleMedium),
            Text(
              '${row.dni}  ·  ${centroNuestro(row.center)}',
              style: estilo.bodySmall,
            ),
            const Divider(),
            Text('Censo ${_censo(source)}', style: estilo.bodySmall),
            Text(person.name, style: estilo.titleMedium),
            Text(
              '${person.dni}  ·  ${person.get(CensusKeys.center)}',
              style: estilo.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Es afiliado'),
                  selected: marca == true,
                  onSelected: (_) => onSi(),
                ),
                ChoiceChip(
                  label: const Text('No es afiliado'),
                  selected: marca == false,
                  onSelected: (_) => onNo(),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.badge_outlined),
                  label: const Text('Ver ficha'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CensusFormPage(person: person, source: source),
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

  void _marcar(String k, bool v) => setState(() {
    if (_marcas[k] == v) {
      _marcas.remove(k);
    } else {
      _marcas[k] = v;
    }
  });

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(plantillaRevisarProvider);
    final casos = async.asData?.value;
    final data = ref.watch(plantillaProvider).asData?.value;
    final ags = ref.watch(censusProviderFor(censusSources.first)).people;
    final pasar = data == null || casos == null
        ? <PorPasar>[]
        : porPasar(data, ags, {for (final c in casos) c.key});
    final nPasar = pasar.where((x) => _marcas[x.key] == true).length;
    final dudas = casos ?? const <RevisarCaso>[];
    final total = dudas.length + pasar.length;
    final claves = [
      for (final c in dudas) c.key,
      for (final x in pasar) x.key,
    ];
    final marcados = claves.where(_marcas.containsKey).length;
    final todos = total > 0 && marcados == total;
    return Scaffold(
      appBar: AppBar(
        title: Text('Plantilla: revisar ($total)'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white54,
            ),
            icon: const Icon(Icons.done_all),
            label: Text(todos ? 'Desmarcar todos' : 'Marcar todos'),
            onPressed: total == 0
                ? null
                : () => setState(() {
                    if (todos) {
                      _marcas.clear();
                    } else {
                      for (final k in claves) {
                        _marcas.putIfAbsent(k, () => true);
                      }
                    }
                  }),
          ),
          IconButton(
            tooltip: 'Listado PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: total == 0 ? null : () => _pdf(dudas, pasar),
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
              data: (_) => total == 0
                  ? const Center(child: Text('Nada que revisar'))
                  : ListView.builder(
                      itemCount: total,
                      itemBuilder: (_, i) {
                        if (i < dudas.length) {
                          final c = dudas[i];
                          return _tarjeta(
                            motivo: c.motivo,
                            row: c.row,
                            person: c.person,
                            source: c.source,
                            marca: _marcas[c.key],
                            onSi: () => _marcar(c.key, true),
                            onNo: () => _marcar(c.key, false),
                          );
                        }
                        final x = pasar[i - dudas.length];
                        return _tarjeta(
                          motivo: '${x.estado}: pasa al AGS Sur',
                          row: x.row,
                          person: x.person,
                          source: x.source,
                          marca: _marcas[x.key],
                          onSi: () => _marcar(x.key, true),
                          onNo: () => _marcar(x.key, false),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: casos == null || total == 0
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: (marcados == 0 || _guardando)
                      ? null
                      : () => _confirmar(casos, pasar),
                  child: Text(
                    _guardando
                        ? 'Trabajando…'
                        : 'Confirmar ($marcados marcados · $nPasar al AGS Sur)',
                  ),
                ),
              ),
            ),
    );
  }
}

/// Número del botón Revisar: dudas más los que pasan al AGS Sur.
int? totalRevisar(WidgetRef ref) {
  final casos = ref.watch(plantillaRevisarProvider).asData?.value;
  final data = ref.watch(plantillaProvider).asData?.value;
  final ags = ref.watch(censusProviderFor(censusSources.first)).people;
  if (casos == null || data == null) return null;
  return casos.length +
      porPasar(data, ags, {for (final c in casos) c.key}).length;
}
