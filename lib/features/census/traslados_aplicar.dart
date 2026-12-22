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

String _tipo(TrasladoKind k) => switch (k) {
  TrasladoKind.agsASevilla => 'AGS_SALE',
  TrasladoKind.provAAgs || TrasladoKind.desempleadoAgs => 'PROV_ALTA',
  TrasladoKind.provASevilla => 'PROV_CENTRO',
  TrasladoKind.agsAProvincia || TrasladoKind.provAProvincia => 'FUERA',
  TrasladoKind.yaEnAgs => 'YA_AGS',
};

bool _pideCentro(String tipo) => tipo != 'FUERA' && tipo != 'YA_AGS';

class TrasladosAplicar extends StatefulWidget {
  const TrasladosAplicar({
    super.key,
    required this.report,
    required this.dudosos,
    required this.centros,
    required this.ope,
    required this.onDone,
  });

  final TrasladoReport report;
  final List<TrasladoHit> dudosos;
  final List<String> centros;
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

  /// Pendientes que se pueden resolver aqui (texto -> filas posibles).
  final _dudas = <String, List<TrasladoHit>>{};

  String _centro(TrasladoHit h) => widget.ope
      ? _centroOpe(h.row.destName)
      : (trasladosCentroCenso[h.row.code] ?? '');

  String _dato(CensusPerson p, String key) => p.get(key).trim();

  Map<String, String> _entrada(TrasladoHit h, String centro) => {
    'tipo': _tipo(h.kind),
    'name': h.person.name,
    'dni': h.person.dni,
    'tel': h.person.get(CensusKeys.phone),
    'centro': centro,
    'fijo': _dato(h.person, CensusKeys.link).toUpperCase() != 'FIJO'
        ? 'SI'
        : 'NO',
  };

  /// Ya no hay nada que cambiar.
  bool _hecho(TrasladoHit h, String centro) {
    if (_dato(h.person, CensusKeys.link).toUpperCase() != 'FIJO') return false;
    final tipo = _tipo(h.kind);
    if (tipo == 'YA_AGS') return true;
    return tipo == 'PROV_CENTRO' &&
        _dato(h.person, CensusKeys.center).toUpperCase() == centro;
  }

  String _detalle(TrasladoHit h) {
    final de = _dato(h.person, CensusKeys.center);
    final v = _dato(h.person, CensusKeys.link);
    return '\n${kindLabel(h.kind)}'
        '\nDe: ${de.isEmpty ? '(sin centro)' : de} → A: ${h.row.destName}'
        '\nVinculación: ${v.isEmpty ? '(vacía)' : v}'
        '${v.toUpperCase() == 'FIJO' ? '' : ' → FIJO'}';
  }

  ({List<Map<String, String>> lista, List<String> pendiente}) _plan() {
    _dudas.clear();
    final porPersona = <String, List<TrasladoHit>>{};
    for (final h in [...widget.report.hits, ...widget.dudosos]) {
      porPersona
          .putIfAbsent('${h.person.dni}|${h.person.name}', () => [])
          .add(h);
    }
    final lista = <Map<String, String>>[];
    final pendiente = <String>[];
    for (final hits in porPersona.values) {
      final destinos = <String, TrasladoHit>{};
      for (final h in hits) {
        final actual = destinos[h.row.destName];
        if (actual == null || (actual.partial && !h.partial)) {
          destinos[h.row.destName] = h;
        }
      }
      final h = destinos.values.first;
      final centro = _centro(h);
      String? motivo;
      if (destinos.length > 1) {
        motivo = 'sale con dos destinos';
      } else if (_hecho(h, centro)) {
        continue;
      } else if (widget.dudosos.contains(h)) {
        motivo = 'nombre dudoso (${h.row.name})';
      } else if (h.partial) {
        motivo = 'nombre parcial (${h.row.name})';
      } else if (h.kind == TrasladoKind.desempleadoAgs) {
        motivo = 'desempleado/a con plaza en AGS Sur';
      } else if (centro.isEmpty && _pideCentro(_tipo(h.kind))) {
        motivo = 'centro sin tabla';
      }
      if (motivo == null) {
        lista.add(_entrada(h, centro));
        continue;
      }
      final texto =
          '${h.person.name}: $motivo'
          '${destinos.values.map(_detalle).join()}';
      _dudas[texto] = destinos.values.toList();
      pendiente.add(texto);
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
        setState(() => _estado = 'No hay cambios automáticos que aplicar.');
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

  /// Pide lo que falte (destino o centro) y el OK para una sola persona.
  Future<Map<String, String>?> _preguntar(String texto) {
    final hits = _dudas[texto]!;
    TrasladoHit? elegido = hits.length == 1 ? hits.first : null;
    String? centro;
    return showDialog<Map<String, String>>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, poner) {
          final h = elegido;
          final falta =
              h != null && _centro(h).isEmpty && _pideCentro(_tipo(h.kind));
          final listo = h != null && (!falta || centro != null);
          return AlertDialog(
            title: const Text('¿Aplicar a esta persona?'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(texto),
                    if (hits.length > 1)
                      DropdownButton<TrasladoHit>(
                        isExpanded: true,
                        hint: const Text('Elige el destino'),
                        value: elegido,
                        items: [
                          for (final x in hits)
                            DropdownMenuItem(
                              value: x,
                              child: Text(x.row.destName),
                            ),
                        ],
                        onChanged: (x) => poner(() {
                          elegido = x;
                          centro = null;
                        }),
                      ),
                    if (falta)
                      DropdownButton<String>(
                        isExpanded: true,
                        hint: const Text('Elige el centro'),
                        value: centro,
                        items: [
                          for (final x in widget.centros)
                            DropdownMenuItem(value: x, child: Text(x)),
                        ],
                        onChanged: (x) => poner(() => centro = x),
                      ),
                    const SizedBox(height: 8),
                    const Text('Se hará copia de los dos censos.'),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: listo
                    ? () => Navigator.pop(
                        c,
                        _entrada(h, falta ? centro! : _centro(h)),
                      )
                    : null,
                child: const Text('OK'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _aplicarUno(String texto) async {
    final m = await _preguntar(texto);
    if (m == null || !mounted) return;
    setState(() {
      _busy = true;
      _estado = 'Comprobando…';
    });
    try {
      var revisar = await _enviar([m], simular: true);
      if (revisar.isEmpty) {
        await syncCensoProxy('', 'copia', const [], simular: false);
        revisar = await _enviar([m], simular: false);
      }
      if (!mounted) return;
      if (revisar.isNotEmpty) {
        setState(() => _estado = 'No se ha aplicado: ${revisar.join(', ')}');
        return;
      }
      setState(() {
        _pendiente = [..._pendiente]..remove(texto);
        _dudas.remove(texto);
        _estado = 'Aplicado: ${m['name']}';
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
            initiallyExpanded: true,
            title: Text('Pendiente de revisar · ${_pendiente.length}'),
            children: [
              TextButton(
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: _pendiente.join('\n\n')),
                ),
                child: const Text('Copiar lista'),
              ),
              for (final s in _pendiente)
                ListTile(
                  dense: true,
                  title: Text(s),
                  subtitle: _dudas.containsKey(s)
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _busy ? null : () => _aplicarUno(s),
                            child: const Text('Resolver y aplicar'),
                          ),
                        )
                      : null,
                ),
            ],
          ),
      ],
    );
  }
}