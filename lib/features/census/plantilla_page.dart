// lib/features/census/plantilla_page.dart

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import 'census_form_page.dart';
import 'census_new_page.dart';
import 'plantilla_centros.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_search.dart';
import 'plantilla_pdf.dart';
import 'plantilla_revisar_page.dart';
import 'census_source.dart';
import 'traslados_matcher.dart';

class PlantillaRow {
  const PlantillaRow({
    required this.name,
    required this.dni,
    required this.off,
    required this.d4,
    required this.center,
    required this.link,
    required this.category,
    required this.pct,
  });
  final String name;
  final String dni;
  final int off;
  final String d4;
  final String center;
  final String link;
  final String category;
  final int? pct;
}

int? _pct(String s) {
  final n = double.tryParse(s.replaceAll('%', '').replaceAll(',', '.').trim());
  if (n == null) return null;
  if (!s.contains('%') && n <= 1) return (n * 100).round();
  return n.round();
}

List<PlantillaRow> readPlantilla(Uint8List bytes) {
  final dec = SpreadsheetDecoder.decodeBytes(bytes);
  final out = <PlantillaRow>[];
  final seen = <String>{};
  for (final t in dec.tables.values) {
    final rows = t.rows;
    var hi = -1;
    for (var k = 0; k < rows.length && k < 10; k++) {
      final h = [for (final c in rows[k]) foldText('${c ?? ''}').trim()];
      if (h.contains('dni') && h.contains('nombre')) {
        hi = k;
        break;
      }
    }
    if (hi < 0) continue;
    final head = [for (final c in rows[hi]) foldText('${c ?? ''}').trim()];
    final iName = head.indexOf('nombre');
    final iDni = head.indexOf('dni');
    final iCat = head.indexWhere((h) => h.contains('categoria'));
    final iLink = head.indexWhere((h) => h.contains('vinculacion'));
    final iCen = head.indexWhere((h) => h.contains('centro'));
    final iJor = head.indexWhere((h) => h.contains('prof'));
    for (final r in rows.skip(hi + 1)) {
      String at(int i) => i >= 0 && i < r.length ? '${r[i] ?? ''}'.trim() : '';
      final name = at(iName);
      final w = dniWindow(at(iDni));
      if (name.isEmpty || w == null) continue;
      if (!seen.add('${w.off}:${w.d4}:${foldText(name)}')) continue;
      out.add(
        PlantillaRow(
          name: name,
          dni: at(iDni),
          off: w.off,
          d4: w.d4,
          center: at(iCen),
          link: at(iLink),
          category: at(iCat),
          pct: _pct(at(iJor)),
        ),
      );
    }
  }
  return out;
}

Map<String, List<CensusPerson>> _idx(List<CensusPerson> list) {
  final m = <String, List<CensusPerson>>{};
  for (final p in list) {
    if (!p.isActive) continue;
    final d = p.dni.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');
    if (d.length != 9) continue;
    for (final off in const [3, 4]) {
      final s = d.substring(off, off + 4);
      if (RegExp(r'^\d{4}$').hasMatch(s)) {
        m.putIfAbsent('$off:$s', () => []).add(p);
      }
    }
  }
  return m;
}

CensusPerson? _best(Map<String, List<CensusPerson>> idx, PlantillaRow r) {
  CensusPerson? best;
  var bs = 0;
  for (final p in idx['${r.off}:${r.d4}'] ?? const <CensusPerson>[]) {
    final s = nameMatch(p.name, r.name, bRecortado: true);
    if (s > bs) {
      best = p;
      bs = s;
    }
  }
  return best;
}

class PlantillaItem {
  const PlantillaItem(this.row, this.person, this.source);
  final PlantillaRow row;
  final CensusPerson? person;
  final CensusSource? source;
  bool get afiliado => person != null;
}

class PlantillaData {
  const PlantillaData(this.items, this.file, this.decididas, this.aviso);
  final List<PlantillaItem> items;
  final String file;
  final Set<String> decididas;
  final String aviso;
}

/// Todas las palabras escritas, en cualquier orden, sobre nombre, centro,
/// categoría, vinculación y DNI enmascarado.
bool plantillaMatches(PlantillaItem it, String query) {
  final tokens = foldText(query)
      .split(RegExp(r'[\s,]+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return true;
  final r = it.row;
  final hay = foldText(
    '${r.name} ${r.center} ${r.category} ${r.link} ${r.dni}',
  );
  return tokens.every(hay.contains);
}

/// Plantilla leída y cruzada una sola vez; la comparten el buscador del hub
/// y la pantalla Plantilla.
final plantillaProvider = FutureProvider<PlantillaData>((ref) async {
  final timer = Timer(const Duration(minutes: 5), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  Future<List<CensusPerson>> load(CensusSource s) async {
    final n = ref.read(censusProviderFor(s).notifier);
    await (ref.read(censusProviderFor(s)).people.isEmpty
        ? n.autoLoad()
        : n.refresh());
    for (var i = 0; i < 300 && ref.read(censusProviderFor(s)).loading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    final st = ref.read(censusProviderFor(s));
    if (st.error != null) throw StateError(st.error!);
    if (st.people.isEmpty) {
      throw StateError('No se pudo cargar el censo ${s.title}.');
    }
    return st.people;
  }

  final base = await fetchPlantillaBaseProxy();
  final rows = readPlantilla(base.bytes);
  if (rows.isEmpty) throw StateError('El archivo no tiene filas válidas.');
  final ags = censusSources.first, gen = censusSources.last;
  final censos = await Future.wait([load(ags), load(gen)]);
  final ia = _idx(censos[0]);
  final ig = _idx(censos[1]);
  final guardadas = <String, List<String>>{};
  var aviso = '';
  try {
    for (final v in (await fetchRevisionProxy()).skip(1)) {
      if (v.length >= 7) guardadas[v[0]] = v;
    }
  } catch (e) {
    aviso = '\nNo se pudieron leer las decisiones guardadas: $e';
  }
  String norm(String d) => d.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');
  (CensusPerson, CensusSource)? buscar(List<String> v) {
    final dni = norm(v[3]);
    for (final s in [ags, gen]) {
      for (final p in ref.read(censusProviderFor(s)).people) {
        if (!p.isActive) continue;
        final igual = dni.isNotEmpty
            ? norm(p.dni) == dni
            : foldText(p.name) == foldText(v[2]);
        if (igual) return (p, s);
      }
    }
    return null;
  }

  final items = <PlantillaItem>[];
  final decididas = <String>{};
  var hechas = 0;
  for (final r in rows) {
    if (++hechas % 200 == 0) await Future<void>.delayed(Duration.zero);
    final key = plantillaKey(r);
    final v = guardadas[key];
    if (v != null && v[6] == 'NO') {
      decididas.add(key);
      items.add(PlantillaItem(r, null, null));
      continue;
    }
    if (v != null && v[6] == 'SI') {
      final c = buscar(v);
      if (c != null) {
        decididas.add(key);
        items.add(PlantillaItem(r, c.$1, c.$2));
        continue;
      }
    }
    final a = _best(ia, r);
    if (a != null) {
      items.add(PlantillaItem(r, a, ags));
      continue;
    }
    final g = _best(ig, r);
    items.add(PlantillaItem(r, g, g == null ? null : gen));
  }
  return PlantillaData(
    items,
    '${base.name} · ${base.updated}',
    decididas,
    aviso,
  );
});

String plantillaKey(PlantillaRow r) => '${r.off}:${r.d4}:${foldText(r.name)}';
class PlantillaTile extends StatelessWidget {
  const PlantillaTile({super.key, required this.item});

  final PlantillaItem item;

  Widget _chip(BuildContext context, String t, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(t, style: Theme.of(context).textTheme.labelMedium),
  );

  @override
  Widget build(BuildContext context) {
    final r = item.row;
    final afil = item.afiliado;
    final base = afil ? Colors.green.shade700 : Colors.grey.shade600;
    final red = r.pct != null && r.pct! < 100;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: afil ? Colors.green.shade50 : Colors.grey.shade200,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: base.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(afil ? Icons.verified : Icons.person_outline, color: base),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${r.dni}  ·  ${r.center}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _chip(context, afil ? 'AFILIADO' : 'NO AFILIADO', base),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (r.link.isNotEmpty) _chip(context, r.link, base),
                if (r.category.isNotEmpty) _chip(context, r.category, base),
                if (r.pct != null)
                  _chip(
                    context,
                    'Jornada ${r.pct}%',
                    red ? Colors.orange : base,
                  ),
              ],
            ),
            if (!afil)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.person_add),
                  label: const Text('Dar de alta'),
                  onPressed: () async {
                    final container = ProviderScope.containerOf(
                      context,
                      listen: false,
                    );
                    final ok = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CensusNewPage(
                          source: censusSources.first,
                          name: r.name,
                          category: r.category,
                          link: r.link,
                          center: centroNuestro(r.center),
                          dniOff: r.off,
                          dniD4: r.d4,
                        ),
                      ),
                    );
                    if (ok == true) container.invalidate(plantillaProvider);
                  },
                ),
              ),
            if (afil)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.badge_outlined),
                  label: Text(
                    'Ver ficha (${item.source == censusSources.first ? 'AGS Sur' : 'Provincial'})',
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CensusFormPage(
                        person: item.person!,
                        source: item.source!,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class PlantillaPage extends ConsumerStatefulWidget {
  const PlantillaPage({super.key});

  @override
  ConsumerState<PlantillaPage> createState() => _PlantillaPageState();
}

class _PlantillaPageState extends ConsumerState<PlantillaPage> {
  String _q = '';
  int _f = 0;

  Future<void> _pdf(PlantillaData d) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await exportPlantillaPdf(
        'Plantilla AGS Sur',
        const ['Nombre', 'DNI', 'Centro', 'Categoría', 'Vinculación', 'Jornada', 'Afiliado'],
        [
          for (final it in d.items)
            if ((_f == 0 || (_f == 1) == it.afiliado) &&
                plantillaMatches(it, _q))
              [
                it.row.name,
                it.row.dni,
                it.row.center,
                it.row.category,
                it.row.link,
                it.row.pct == null ? '' : '${it.row.pct}%',
                it.afiliado ? 'SI' : 'NO',
              ],
        ],
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo crear el PDF: $e')),
      );
    }
  }

  Widget _content(PlantillaData d) {
    final shown = [
      for (final it in d.items)
        if ((_f == 0 || (_f == 1) == it.afiliado) && plantillaMatches(it, _q))
          it,
    ];
    final afil = d.items.where((i) => i.afiliado).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${d.file}${d.aviso}', style: Theme.of(context).textTheme.bodySmall),
        Text(
          'Plantilla: ${d.items.length} · Afiliados: $afil · No afiliados: ${d.items.length - afil}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(
            hintText: 'Buscar por nombre, centro, categoría o DNI',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final e in const ['Todos', 'Afiliados', 'No afiliados'].indexed)
              ChoiceChip(
                label: Text(e.$2),
                selected: _f == e.$1,
                onSelected: (_) => setState(() => _f = e.$1),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _q.trim().isEmpty && _f == 0
              ? '${shown.length} personas'
              : '${shown.length} de ${d.items.length}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('Sin resultados'))
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (_, i) => PlantillaTile(item: shown[i]),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(plantillaProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plantilla AGS Sur de Sevilla'),
        actions: [
          IconButton(
            tooltip: 'Listado PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: async.asData == null
                ? null
                : () => _pdf(async.asData!.value),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(
              'Revisar (${totalRevisar(ref) ?? '...'})',
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PlantillaRevisarPage()),
            ),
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
              error: (e, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$e',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(plantillaProvider),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
              skipError: true,
              data: _content,
            ),
          ),
        ),
      ),
    );
  }
}