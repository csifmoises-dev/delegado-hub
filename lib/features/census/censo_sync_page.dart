// lib/features/census/censo_sync_page.dart
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'censo_sync.dart';
import 'censo_sync_pdf.dart';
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
  bool _pdfBusy = false;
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

  String _d(String s) => s.trim().isEmpty ? '(sin DNI)' : s.trim();
  String _t(String s) => s.trim().isEmpty ? '(sin tel.)' : s.trim();
  String _c(CensusPerson p) {
    final c = p.get(CensusKeys.center);
    return c.isEmpty ? '(sin centro)' : c;
  }

  String _p(CensusPerson p) {
    final c = p.get(CensusKeys.center);
    return '${p.name} · ${_d(p.dni)} · ${_t(p.phone)} · ${c.isEmpty ? '(sin centro)' : c}';
  }

  String _r(SyncRow r) =>
      '${r.name} · ${_d(r.dni)} · ${_t(r.phone)} · ${r.center.isEmpty ? '(sin centro)' : r.center} · ${r.company}';

  List<String> _fills(List<SyncFill> list, String Function(SyncFill) f) => [
    for (final x in list) f(x),
  ];

  String _summary(SyncReport rep) =>
      '$_fileName · ${rep.fileRows} filas · coinciden con AGS Sur: '
      '${rep.matchedAgs} · con Provincial: ${rep.matchedGen}';

  /// Apartados del informe: los usan la pantalla y el PDF.
  List<(String, List<String>)> _sections(SyncReport rep) => [
    ('Están en el Censo AGS Sur y NO en el NUEVO CENSO · posibles desafiliados (revisar)', [
      for (final p in rep.agsPosibles) _p(p),
    ]),
    ('Están en el Censo AGS Sur y NO en el NUEVO CENSO · alta posterior al 9-12 o nunca en el Provincial (no se tocan)', [
      for (final p in rep.agsNoEval) _p(p),
    ]),
    ('Están en el Censo Provincial y NO en el NUEVO CENSO · se quitarían del Provincial', [
      for (final p in rep.genMissing) _p(p),
    ]),
    ('NO están en ningún censo y SÍ en el NUEVO CENSO · alta nueva → AGS Sur', [for (final r in rep.altasAgs) _r(r)]),
    ('NO están en ningún censo y SÍ en el NUEVO CENSO · alta nueva → Jubilados (No activos)', [
      for (final r in rep.altasJub) _r(r),
    ]),
    ('NO están en ningún censo y SÍ en el NUEVO CENSO · alta nueva → Provincial', [for (final r in rep.altasGen) _r(r)]),
    ('NO están en ningún censo y SÍ en el NUEVO CENSO · alta a revisar (empresa AREA SUR, centro no reconocido)', [
      for (final r in rep.altasRevisar) _r(r),
    ]),
    (
      'Están en el censo y en el NUEVO CENSO · DNI vacío o distinto: se rellena con el del NUEVO CENSO',
      _fills(
        rep.dniFills,
        (x) =>
            '${x.person.name} · DNI: ${x.person.dni.isEmpty ? '(vacío)' : x.person.dni} → ${x.value} · ${_t(x.person.phone)} · ${_c(x.person)}',
      ),
    ),
    (
      'Están en el censo y en el NUEVO CENSO · teléfono vacío: se rellena con el del NUEVO CENSO',
      _fills(rep.phoneFills, (x) => '${x.person.name} · ${_d(x.person.dni)} · tel. nuevo: ${x.value} · ${_c(x.person)}'),
    ),
    (
      'Están en el censo y en el NUEVO CENSO · centro vacío: se rellena con el del NUEVO CENSO',
      _fills(rep.centerFills, (x) => '${x.person.name} · ${_d(x.person.dni)} · ${_t(x.person.phone)} · centro nuevo: ${x.value}'),
    ),
    (
      'Están en el censo y en el NUEVO CENSO · centro vacío y el del NUEVO CENSO no coincide con ningún centro del AGS Sur (revisar)',
      _fills(rep.centerReview, (x) => '${x.person.name} · ${_d(x.person.dni)} · ${_t(x.person.phone)} · centro en archivo: ${x.value}'),
    ),
    ('Mismo teléfono en un censo y en el NUEVO CENSO, pero nombre distinto (revisar)', rep.dudosos),
    ('Alta nueva con el mismo nombre que otra persona de nuestros censos, pero otro DNI (aviso)', rep.mismoNombre),
    (
      'Están en el Censo Provincial y el NUEVO CENSO los sitúa en AGS Sur (solo lista, no se tocan)',
      rep.provinciaEnAgs,
    ),
  ];

    List<String> _cut(String s, String sep, int n) {
    final p = s.split(sep);
    if (p.length == n) return p;
    return [s, for (var i = 1; i < n; i++) ''];
  }

  List<String> _avisoNombre(String s) {
    final m = RegExp(
      r'(.*?): archivo (.*?) \u00B7 ya en (.*?) con (.*)',
    ).firstMatch(s);
    if (m == null) return [s, '', '', ''];
    return [m.group(1)!, m.group(2)!, m.group(3)!, m.group(4)!];
  }

  /// Mismos apartados que _sections, pero en columnas (para el PDF).
  List<(String, List<String>, List<List<String>>)> _tables(SyncReport rep) {
    final titles = [for (final s in _sections(rep)) s.$1];
    const hp = ['Nombre', 'DNI', 'Tel\u00E9fono', 'Centro'];
    const hr = ['Nombre', 'DNI', 'Tel\u00E9fono', 'Centro', 'Empresa'];
    List<List<String>> ps(List<CensusPerson> l) => [
      for (final p in l) [p.name, _d(p.dni), _t(p.phone), _c(p)],
    ];
    List<List<String>> rs(List<SyncRow> l) => [
      for (final r in l)
        [
          r.name,
          _d(r.dni),
          _t(r.phone),
          r.center.isEmpty ? '(sin centro)' : r.center,
          r.company,
        ],
    ];
    final data = <(List<String>, List<List<String>>)>[
      (hp, ps(rep.agsPosibles)),
      (hp, ps(rep.agsNoEval)),
      (hp, ps(rep.genMissing)),
      (hr, rs(rep.altasAgs)),
      (hr, rs(rep.altasJub)),
      (hr, rs(rep.altasGen)),
      (hr, rs(rep.altasRevisar)),
      (
        const ['Nombre', 'DNI actual', 'DNI nuevo', 'Tel\u00E9fono', 'Centro'],
        [
          for (final x in rep.dniFills)
            [
              x.person.name,
              x.person.dni.isEmpty ? '(vac\u00EDo)' : x.person.dni,
              x.value,
              _t(x.person.phone),
              _c(x.person),
            ],
        ],
      ),
      (
        const ['Nombre', 'DNI', 'Tel\u00E9fono nuevo', 'Centro'],
        [
          for (final x in rep.phoneFills)
            [x.person.name, _d(x.person.dni), x.value, _c(x.person)],
        ],
      ),
      (
        const ['Nombre', 'DNI', 'Tel\u00E9fono', 'Centro nuevo'],
        [
          for (final x in rep.centerFills)
            [x.person.name, _d(x.person.dni), _t(x.person.phone), x.value],
        ],
      ),
      (
        const ['Nombre', 'DNI', 'Tel\u00E9fono', 'Centro en archivo'],
        [
          for (final x in rep.centerReview)
            [x.person.name, _d(x.person.dni), _t(x.person.phone), x.value],
        ],
      ),
      (
        const ['En nuestro censo', 'En el NUEVO CENSO'],
        [for (final s in rep.dudosos) _cut(s, '  \u2194  ', 2)],
      ),
      (
        const ['Nombre', 'DNI archivo', 'Ya en', 'DNI en censo'],
        [for (final s in rep.mismoNombre) _avisoNombre(s)],
      ),
      (
        const ['Nombre', 'Centro', 'Empresa'],
        [for (final s in rep.provinciaEnAgs) _cut(s, ' \u00B7 ', 3)],
      ),
    ];
    if (data.length != titles.length) {
      throw StateError('Apartados desalineados');
    }
    return [
      for (var i = 0; i < data.length; i++) (titles[i], data[i].$1, data[i].$2),
    ];
  }
  Future<void> _pdf(SyncReport rep) async {
    setState(() {
      _pdfBusy = true;
      _error = null;
    });
    try {
      await exportSyncPdf(
        _fileName ?? 'censo',
        _summary(rep),
        _tables(rep),
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo crear el PDF: $e');
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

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
          ListTile(
            dense: true,
            title: Text('… y ${lines.length - cap} más (todas en el PDF)'),
          ),
      ],
    );
  }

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
                  _summary(rep),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _pdfBusy ? null : () => _pdf(rep),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text(
                      _pdfBusy
                          ? 'Creando PDF…'
                          : 'Descargar PDF con todos los listados',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final s in _sections(rep)) _tile(s.$1, s.$2),
              ],
            ],
          ),
        ),
      ),
    );
  }
}