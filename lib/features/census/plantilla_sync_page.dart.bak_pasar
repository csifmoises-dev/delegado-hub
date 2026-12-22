// lib/features/census/plantilla_sync_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_search.dart';
import 'census_source.dart';
import 'plantilla_centros.dart';
import 'plantilla_page.dart';
import 'plantilla_pdf.dart';
import 'traslados_matcher.dart';

typedef _Cambio = ({String key, CensusPerson p, String centro, String estado});

String _dni(String d) => d.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');

/// Afiliados de la plantilla que no están activos en AGS Sur.
List<_Cambio> _cambios(PlantillaData data, List<CensusPerson> ags) {
  final out = <_Cambio>[];
  final seen = <String>{};
  for (final it in data.items) {
    final r = it.row;
    var p = it.person;
    var estado = '';
    if (p != null && it.source == censusSources.first) {
      final centro = p.get(CensusKeys.center).trim().toUpperCase();
      if (centro != 'DESEMPLEADOS') continue;
      estado = 'Desempleado en AGS Sur';
    } else {
      // Marcado a mano como no afiliado en Revisar.
      if (p == null && data.decididas.contains(plantillaKey(r))) continue;
      CensusPerson? baja;
      for (final a in ags) {
        if (a.isActive) continue;
        final d = _dni(a.dni);
        if (d.length == 9 &&
            d.substring(r.off, r.off + 4) == r.d4 &&
            nameMatch(a.name, r.name, bRecortado: true) > 0) {
          baja = a;
          break;
        }
      }
      if (baja != null) {
        p = baja;
        estado = 'Baja en AGS Sur';
      } else if (p != null) {
        estado = 'Solo en Provincial';
      }
    }
    if (p == null) continue;
    if (p.get(CensusKeys.center).toUpperCase().contains('JUBILAD')) continue;
    final key = _dni(p.dni).isNotEmpty ? _dni(p.dni) : foldText(p.name);
    if (!seen.add(key)) continue;
    out.add((key: key, p: p, centro: r.center, estado: estado));
  }
  out.sort((a, b) => foldText(a.p.name).compareTo(foldText(b.p.name)));
  return out;
}

class PlantillaSyncPage extends ConsumerStatefulWidget {
  const PlantillaSyncPage({super.key});

  @override
  ConsumerState<PlantillaSyncPage> createState() => _PlantillaSyncPageState();
}

class _PlantillaSyncPageState extends ConsumerState<PlantillaSyncPage> {
  final _off = <String>{};
  bool _busy = false;
  String _resultado = '';
  List<String> _revisar = [];

  String _resumen(List<String> avisos, List<String> revisar, int total) {
    final re = avisos.where((a) => a.startsWith('REACTIVAR ')).length;
    final pasa = avisos.where((a) => a.startsWith('PASA AL AGS SUR ')).length;
    final otros = avisos.where(
      (a) =>
          !a.startsWith('REACTIVAR ') &&
          !a.startsWith('PASA AL AGS SUR ') &&
          !a.startsWith('SIMULACRO'),
    );
    return [
      'Marcados: $total',
      'Se reactivan: $re',
      'Pasan desde el Provincial: $pasa',
      'A revisar: ${revisar.length}',
      'Sin cambios: ${total - re - pasa - revisar.length}',
      ...otros,
    ].join('\n');
  }

  Future<void> _run(List<_Cambio> sel) async {
    final messenger = ScaffoldMessenger.of(context);
    final lista = [
      for (final c in sel)
        {'name': c.p.name, 'dni': c.p.dni, 'tel': c.p.phone, 'centro': centroNuestro(c.centro)},
    ];
    setState(() => _busy = true);
    try {
      final sim = await activarAgsProxy(lista, simular: true);
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Simulación'),
          content: SingleChildScrollView(
            child: Text(_resumen(sim.avisos, sim.revisar, lista.length)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      final res = await activarAgsProxy(lista, simular: false);
      if (!mounted) return;
      final simulado = res.avisos.any((a) => a.startsWith('SIMULACRO'));
      setState(() {
        _resultado =
            '${simulado ? 'SIMULACRO: no se ha escrito nada' : 'Aplicado'}\n'
            '${_resumen(res.avisos, res.revisar, lista.length)}';
        _revisar = res.revisar;
      });
      if (!simulado) {
        for (final s in censusSources) {
          ref.read(censusProviderFor(s).notifier).loadFromGoogle();
        }
        ref.invalidate(plantillaProvider);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pdf() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await exportPlantillaPdf(
        'Plantilla a revisar',
        const ['Persona y motivo'],
        [
          for (final r in _revisar) [r],
        ],
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo crear el PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final plantilla = ref.watch(plantillaProvider);
    final ags = ref.watch(censusProviderFor(censusSources.first)).people;
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronizar plantilla')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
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
              data: (d) {
                final all = _cambios(d, ags);
                final sel = [
                  for (final c in all)
                    if (!_off.contains(c.key)) c,
                ];
                final todos = sel.length == all.length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.file, style: Theme.of(context).textTheme.bodySmall),
                    Text(
                      'Para pasar al AGS Sur: ${all.length} · Marcados: ${sel.length}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: all.isEmpty || _busy
                          ? null
                          : () => setState(() {
                              if (todos) {
                                _off.addAll(all.map((c) => c.key));
                              } else {
                                _off.clear();
                              }
                            }),
                      child: Text(todos ? 'Desmarcar todos' : 'Marcar todos'),
                    ),
                    if (_resultado.isNotEmpty) Text(_resultado),
                    if (_revisar.isNotEmpty)
                      TextButton.icon(
                        onPressed: _pdf,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text('PDF de lo que hay que revisar'),
                      ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: all.length,
                        itemBuilder: (_, i) {
                          final c = all[i];
                          return CheckboxListTile(
                            value: !_off.contains(c.key),
                            title: Text(c.p.name),
                            subtitle: Text('${c.estado} · ${centroNuestro(c.centro)}'),
                            onChanged: _busy
                                ? null
                                : (v) => setState(() {
                                    if (v == true) {
                                      _off.remove(c.key);
                                    } else {
                                      _off.add(c.key);
                                    }
                                  }),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_busy) const LinearProgressIndicator(),
                    FilledButton.icon(
                      onPressed: _busy || sel.isEmpty ? null : () => _run(sel),
                      icon: const Icon(Icons.sync),
                      label: const Text('REALIZAR SINCRONIZACIÓN'),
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