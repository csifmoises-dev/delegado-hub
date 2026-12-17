// lib/features/census/censo_sync_page.dart
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'censo_sync.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';

class CensoSyncPage extends ConsumerStatefulWidget {
  const CensoSyncPage({super.key});

  @override
  ConsumerState<CensoSyncPage> createState() => _CensoSyncPageState();
}

class _CensoSyncPageState extends ConsumerState<CensoSyncPage> {
  SyncReport? _report;
  String? _fileName;
  String? _error;
  bool _busy = false;
  List<Map<String, String>>? _files;
  String? _listError;
  bool _listBusy = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadList);
  }

  Future<void> _loadList() async {
    setState(() {
      _listBusy = true;
      _listError = null;
    });
    try {
      final l = await fetchCarpetaProxy('censo');
      if (mounted) setState(() => _files = l);
    } catch (e) {
      if (mounted) {
        setState(() => _listError = 'No se pudo leer la carpeta de Drive: $e');
      }
    } finally {
      if (mounted) setState(() => _listBusy = false);
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } catch (e) {
      _error = 'No se pudo leer el archivo: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _analyze(Uint8List bytes, String name) async {
    final rows = readCensoFile(bytes);
    if (rows.isEmpty) {
      _error = 'El archivo no tiene filas válidas.';
      return;
    }
    final src = censusSources;
    await ref.read(censusProviderFor(src.first).notifier).autoLoad();
    await ref.read(censusProviderFor(src.last).notifier).autoLoad();
    final ags = ref.read(censusProviderFor(src.first)).people;
    final gen = ref.read(censusProviderFor(src.last)).people;
    if (ags.isEmpty || gen.isEmpty) {
      _error = 'No se pudieron cargar los censos.';
      return;
    }
    _report = analyzeCensoSync(rows, ags, gen);
    _fileName = name;
  }

  Future<void> _pick() => _run(() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (result.isEmpty) return;
    final file = result.first;
    await _analyze(await file.readAsBytes(), file.name);
  });

  Future<void> _openRemote(Map<String, String> f) => _run(() async {
    final bytes = await fetchArchivoProxy('censo', f['id'] ?? '');
    await _analyze(bytes, f['name'] ?? '');
  });

  String _p(CensusPerson p) {
    final c = p.get(CensusKeys.center);
    return '${p.name} · ${c.isEmpty ? '(sin centro)' : c}';
  }

  String _r(SyncRow r) =>
      '${r.name} · ${r.center.isEmpty ? '(sin centro)' : r.center} · ${r.company}';

  Widget _tile(String title, List<String> lines) {
    if (lines.isEmpty) return const SizedBox.shrink();
    const cap = 200;
    return ExpansionTile(
      title: Text(
        '$title · ${lines.length}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      children: [
        for (final l in lines.take(cap)) ListTile(dense: true, title: Text(l)),
        if (lines.length > cap)
          ListTile(dense: true, title: Text('… y ${lines.length - cap} más')),
      ],
    );
  }

  List<String> _fills(List<SyncFill> list, String Function(SyncFill) f) => [
    for (final x in list) f(x),
  ];

  Widget _folder(ColorScheme cs) {
    final files = _files;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Archivos de la carpeta de Drive (el más reciente arriba)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Actualizar lista',
              onPressed: (_listBusy || _busy) ? null : _loadList,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (_listBusy)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_listError != null)
          Text(_listError!, style: TextStyle(color: cs.error)),
        if (files != null && files.isEmpty)
          const Text('La carpeta no tiene archivos Excel ni Google Sheets.'),
        if (files != null)
          for (final f in files)
            ListTile(
              dense: true,
              leading: const Icon(Icons.table_chart),
              title: Text(f['name'] ?? ''),
              subtitle: Text('${f['tipo'] ?? ''} · ${f['updated'] ?? ''}'),
              onTap: _busy ? null : () => _openRemote(f),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rep = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronizar censo')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Elige el censo provincial de la carpeta de Drive. Se compara '
                'con AGS Sur y Provincial por DNI y, si no, por teléfono y '
                'nombre. Simulación: no se modifica nada.',
              ),
              const SizedBox(height: 12),
              _folder(cs),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.attach_file),
                label: const Text('Elegir un archivo del equipo'),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: cs.error)),
                ),
              if (rep != null) ...[
                const Divider(height: 24),
                Text(
                  '$_fileName · ${rep.fileRows} filas · coinciden con AGS Sur: '
                  '${rep.matchedAgs} · con Provincial: ${rep.matchedGen}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _tile('AGS Sur que no están en el archivo (→ Desafiliados)', [
                  for (final p in rep.agsMissing) _p(p),
                ]),
                _tile(
                  'Provincial que no están en el archivo (→ Desafiliados)',
                  [for (final p in rep.genMissing) _p(p)],
                ),
                _tile('Altas nuevas → AGS Sur', [
                  for (final r in rep.altasAgs) _r(r),
                ]),
                _tile('Altas nuevas → Provincial', [
                  for (final r in rep.altasGen) _r(r),
                ]),
                _tile(
                  'Altas a revisar (empresa AREA SUR, centro no reconocido)',
                  [for (final r in rep.altasRevisar) _r(r)],
                ),
                _tile(
                  'DNI a rellenar o corregir',
                  _fills(
                    rep.dniFills,
                    (x) =>
                        '${x.person.name}: ${x.person.dni.isEmpty ? '(vacío)' : x.person.dni} → ${x.value}',
                  ),
                ),
                _tile(
                  'Teléfono vacío a rellenar',
                  _fills(rep.phoneFills, (x) => '${x.person.name}: ${x.value}'),
                ),
                _tile(
                  'Centro vacío a rellenar',
                  _fills(
                    rep.centerFills,
                    (x) => '${x.person.name}: ${x.value}',
                  ),
                ),
                _tile(
                  'Centro vacío, valor del archivo no reconocido (revisar)',
                  _fills(
                    rep.centerReview,
                    (x) => '${x.person.name}: ${x.value}',
                  ),
                ),
                _tile('Mismo teléfono, nombre distinto (revisar)', rep.dudosos),
                _tile(
                  'Ya en Provincial; el archivo los sitúa en AGS Sur (no se mueven)',
                  rep.provinciaEnAgs,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
