// lib/features/census/plantilla_pasar.dart
import 'package:material_ui/material_ui.dart';

import 'census_person.dart';
import 'census_proxy.dart';
import 'census_search.dart';
import 'census_source.dart';
import 'census_jubilados_page.dart';
import 'plantilla_centros.dart';
import 'plantilla_page.dart';
import 'plantilla_pdf.dart';
import 'traslados_matcher.dart';

String _dni(String d) => d.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');

class PorPasar {
  const PorPasar(this.row, this.person, this.source, this.estado);
  final PlantillaRow row;
  final CensusPerson person;
  final CensusSource source;
  final String estado;
  String get key => plantillaKey(row);
  Map<String, String> get envio => {
    'name': person.name,
    'dni': person.dni,
    'tel': person.phone,
    'centro': centroNuestro(row.center),
  };
}

/// Afiliados de la plantilla que no están activos en AGS Sur.
List<PorPasar> porPasar(
  PlantillaData data,
  List<CensusPerson> ags,
  Set<String> pendientes,
) {
  bool parado(CensusPerson p) =>
      p.get(CensusKeys.center).trim().toUpperCase() == 'DESEMPLEADOS';
  bool yaActivo(CensusPerson p) => ags.any(
    (a) =>
        a.isActive &&
        !parado(a) &&
        ((_dni(p.dni).length == 9 && _dni(a.dni) == _dni(p.dni)) ||
            (p.phone.isNotEmpty &&
                a.phone == p.phone &&
                nameMatch(a.name, p.name) > 0)),
  );

  final out = <PorPasar>[];
  final seen = <String>{};
  for (final it in data.items) {
    final r = it.row;
    final key = plantillaKey(r);
    if (pendientes.contains(key)) continue;
    var p = it.person;
    var source = it.source;
    var estado = '';
    if (p != null && source == censusSources.first) {
      if (!parado(p)) continue;
      estado = 'Desempleado en AGS Sur';
    } else {
      if (p == null && data.decididas.contains(key)) continue;
      if (p != null) estado = 'Solo en Provincial';
      for (final a in ags) {
        if (a.isActive) continue;
        final d = _dni(a.dni);
        if (d.length == 9 &&
            d.substring(r.off, r.off + 4) == r.d4 &&
            nameMatch(a.name, r.name, bRecortado: true) > 0) {
          p = a;
          source = censusSources.first;
          estado = 'Baja en AGS Sur';
          break;
        }
      }
    }
    if (p == null || source == null) continue;
    if (esJubilado(p) || yaActivo(p)) continue;
    if (!seen.add(_dni(p.dni).isNotEmpty ? _dni(p.dni) : foldText(p.name))) {
      continue;
    }
    out.add(PorPasar(r, p, source, estado));
  }
  out.sort((a, b) => a.row.name.compareTo(b.row.name));
  return out;
}
String _texto(List<String> avisos, List<String> revisar, int total) => [
  'Candidatos: $total',
  'Se reactivan: ${avisos.where((a) => a.startsWith('REACTIVAR ')).length}',
  'Pasan desde el Provincial: ${avisos.where((a) => a.startsWith('PASA AL AGS SUR ')).length}',
  'A revisar: ${revisar.length}',
  '',
  ...avisos,
  ...revisar,
].join('\n');

/// Aplica y muestra el resultado. Devuelve true si se ha escrito.
Future<bool> pasarAlAgs(
  BuildContext context,
  List<Map<String, String>> lista,
) async {
  final res = await activarAgsProxy(lista, simular: false);
  final simulado = res.avisos.any((a) => a.startsWith('SIMULACRO'));
  if (!context.mounted) return !simulado;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(simulado ? 'Simulacro: no se ha escrito' : 'Aplicado'),
      content: SingleChildScrollView(
        child: Text(_texto(res.avisos, res.revisar, lista.length)),
      ),
      actions: [
        if (res.revisar.isNotEmpty)
          TextButton(
            onPressed: () => exportPlantillaPdf(
              'Plantilla a revisar',
              const ['Persona y motivo'],
              [
                for (final x in res.revisar) [x],
              ],
            ),
            child: const Text('PDF a revisar'),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
  return !simulado;
}