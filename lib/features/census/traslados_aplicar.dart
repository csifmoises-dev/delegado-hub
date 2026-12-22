// lib/features/census/traslados_aplicar.dart
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'census_person.dart';
import 'census_proxy.dart';
import 'census_search.dart';
import 'traslados_destinos.dart';
import 'traslados_matcher.dart';

/// Nombre del censo para un centro del listado de OPE ('' = sin tabla).
String _centroOpe(String s) {
  final t = foldText(s).toLowerCase();
  if (t.contains('apoyo')) {
    if (t.contains('sevilla sur') || t.contains('sur de sevilla')) {
      return 'DISPOSITIVO DE APOYO SEVILLA SUR';
    }
    if (t.contains('aljarafe')) return 'DISPOSITIVO DE APOYO ALJARAFE';
    if (t.contains('sevilla norte')) return 'DISPOSITIVO DE APOYO SEVILLA NORTE';
    if (t.contains('sevilla este')) return 'DISPOSITIVO DE APOYO SEVILLA ESTE';
    if (t.contains('sevilla')) return 'DISPOSITIVO DE APOYO SEVILLA';
    return '';
  }
  if (t.contains('valme')) return 'H. VALME';
  if (t.contains('macarena')) return 'H. MACARENA';
  if (t.contains('rocio')) return 'H. VIRGEN DEL ROCIO';
  if (t.contains('osuna')) return 'HOSPITAL MERCED DE OSUNA';
  return '';
}

class TrasladosAplicar extends StatefulWidget {
  const TrasladosAplicar({
    super.key,
    required this.report,
    required this.ope,
    required this.onDone,
  });

  final TrasladoReport report;
  final bool ope;
  final Future<void> Function(int pendientes) onDone;

  @override
  State<TrasladosAplicar> createState() => _TrasladosAplicarState();
}

class _TrasladosAplicarState extends State<TrasladosAplicar>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _busy = false;
  String _estado = '';
  List<String> _pendiente = [];

  ({List<Map<String, String>> lista, List<String> pendiente}) _plan() {
    final destinos = <String, Set<String>>{};
    for (final h in widget.report.hits) {
      destinos
          .putIfAbsent('${h.person.dni}|${h.person.name}', () => {})
          .add(h.row.destName);
    }
    final lista = <Map<String, String>>[];
    final pendiente = <String>[];
    final vistos = <String>{};
    for (final h in widget.report.hits) {
      final p = h.person;
      final key = '${p.dni}|${p.name}';
      if (!vistos.add(key)) continue;
      if (destinos[key]!.length > 1) {
        pendiente.add('${p.name}: sale con dos destinos');
        continue;
      }
      if (h.partial) {
        pendiente.add('${p.name}: nombre parcial (${h.row.name})');
        continue;
      }
      if (h.kind == TrasladoKind.desempleadoAgs) {
        pendiente.add('${p.name}: desempleado/a con plaza en AGS Sur');
        continue;
      }
      final tipo = switch (h.kind) {
        TrasladoKind.agsASevilla => 'AGS_SALE',
        TrasladoKind.provAAgs => 'PROV_ALTA',
        TrasladoKind.provASevilla => 'PROV_CENTRO',
        TrasladoKind.agsAProvincia || TrasladoKind.provAProvincia => 'FUERA',
        _ => 'YA_AGS',
      };
      final centro = widget.ope
          ? _centroOpe(h.row.destName)
          : (trasladosCentroCenso[h.row.code] ?? '');
      if (centro.isEmpty && tipo != 'FUERA' && tipo != 'YA_AGS') {
        pendiente.add('${p.name}: centro sin tabla (${h.row.destName})');
        continue;
      }
      final fijo = p.get(CensusKeys.link).trim().toUpperCase() != 'FIJO';
      if (tipo == 'YA_AGS' && !fijo) continue;
      lista.add({
        'tipo': tipo,
        'name': p.name,
        'dni': p.dni,
        'tel': p.get(CensusKeys.phone),
        'centro': centro,
        'fijo': fijo ? 'SI' : 'NO',
      });
    }
    return (lista: lista, pendiente: pendiente);
  }

  Future<List<String>> _enviar(
    List<Map<String, String>> lista, {
    required bool simular,
  }) async {
    final revisar = <String>[];
    var hechos = 0;
    for (final salida in const [false, true]) {
      final parte = [
        for (final m in lista)
          if ((m['tipo'] == 'AGS_SALE' || m['tipo'] == 'FUERA') == salida) m,
      ];
      final n = salida ? 3 : 10;
      for (var i = 0; i < parte.length; i += n) {
        final tanda = parte.skip(i).take(n).toList();
        final r = await syncCensoProxy(
          '',
          'traslados',
          tanda,
          simular: simular,
          copia: false,
        );
        revisar.addAll(r.revisar);
        hechos += tanda.length;
        if (mounted) {
          setState(() => _estado =
              '${simular ? 'Simulando' : 'Aplicando'} $hechos de ${lista.length}…');
        }
      }
    }
    return revisar;
  }

  Future<void> _sincronizar() async {
    final plan = _plan();
    setState(() {
      _busy = true;
      _estado = 'Simulando…';
      _pendiente = plan.pendiente;
    });
    try {
      if (plan.lista.isEmpty) {
        setState(() => _estado = 'No hay cambios que aplicar.');
        await widget.onDone(plan.pendiente.length);
        return;
      }
      final revisar = await _enviar(plan.lista, simular: true);
      if (!mounted) return;
      int n(String t) => plan.lista.where((m) => m['tipo'] == t).length;
      final fijos = plan.lista.where((m) => m['fijo'] == 'SI').length;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Confirmar sincronización'),
          content: Text(
            'Pasan al AGS Sur: ${n('PROV_ALTA')}\n'
            'Salen del AGS Sur: ${n('AGS_SALE')}\n'
            'Cambian de centro (Provincial): ${n('PROV_CENTRO')}\n'
            'Otra provincia: ${n('FUERA')}\n'
            'Pasan a FIJO: $fijos\n\n'
            'Sin tocar (pendiente): ${plan.pendiente.length + revisar.length}\n\n'
            'Se hará copia de los dos censos antes de escribir.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      );
      if (ok != true) {
        setState(() {
          _estado = 'Cancelado: no se ha escrito nada.';
          _pendiente = [...plan.pendiente, ...revisar];
        });
        return;
      }
      setState(() => _estado = 'Copiando los dos censos…');
      await syncCensoProxy('', 'copia', const [], simular: false);
      final real = await _enviar(plan.lista, simular: false);
      if (!mounted) return;
      setState(() {
        _estado = 'Sincronización terminada.';
        _pendiente = [...plan.pendiente, ...real];
      });
      await widget.onDone(_pendiente.length);
    } catch (e) {
      if (mounted) {
        setState(() => _estado = 'Se ha parado: $e. Puedes repetirlo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _sincronizar,
          icon: const Icon(Icons.sync),
          label: const Text('REALIZAR SINCRONIZACION'),
        ),
        if (_estado.isNotEmpty) Text(_estado),
        if (_pendiente.isNotEmpty)
          ExpansionTile(
            title: Text('Pendiente de revisar · ${_pendiente.length}'),
            children: [
              TextButton(
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: _pendiente.join('\n')),
                ),
                child: const Text('Copiar lista'),
              ),
              for (final s in _pendiente) ListTile(dense: true, title: Text(s)),
            ],
          ),
      ],
    );
  }
}