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

/// (título, cabeceras, filas)
typedef _Sec = (String, List<String>, List<List<String>>);

const _legend =
    'AUTOMÁTICO = se aplicará solo (siempre tras simulación y confirmación) · '
    'REVISAS TÚ = no se hace nada hasta que decidas · '
    'SOLO INFORMA = no se toca. Lo que se aplique a una persona de AGS Sur '
    'se aplica también en el Provincial.';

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

  String _summary(SyncReport rep) =>
      'Censo Nuevo: $_fileName · ${rep.fileRows} filas · coinciden con el '
      'Censo AGS Sur: ${rep.matchedAgs} · con el Censo Provincial: '
      '${rep.matchedGen}';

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

  /// Apartados del informe, en el orden en que se muestran (pantalla y PDF).
  List<_Sec> _secs(SyncReport rep) {
    const hp = ['Nombre', 'DNI', 'Teléfono', 'Centro'];
    const hr = ['Nombre', 'DNI', 'Teléfono', 'Centro', 'Empresa'];
    const hd = ['Nombre', 'DNI actual', 'DNI nuevo', 'Teléfono', 'Centro'];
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
    List<List<String>> dnis(List<SyncFill> l) => [
      for (final x in l)
        [
          x.person.name,
          x.person.dni.isEmpty ? '(vacío)' : x.person.dni,
          x.value,
          _t(x.person.phone),
          _c(x.person),
        ],
    ];
    return [
      (
        'AGS SUR 1 · Altas nuevas [AUTOMÁTICO] · se dan de alta en el Censo AGS Sur',
        hr,
        rs(rep.altasAgs),
      ),
      (
        'AGS SUR 2 · Altas de jubilados [AUTOMÁTICO] · se dan de alta como no activos',
        hr,
        rs(rep.altasJub),
      ),
      (
        'AGS SUR 3 · Posibles desafiliados, no están en el Censo Nuevo [REVISAS TÚ] · no se hace nada hasta que elijas: sigue, fuera del AGS o desafiliado',
        hp,
        ps(rep.agsPosibles),
      ),
      (
        'AGS SUR 4 · Altas recientes (después del 9-12) o sin DNI [SOLO INFORMA] · no se tocan y no se quitan del Provincial',
        hp,
        ps(rep.agsNoEval),
      ),
      (
        'PROVINCIAL 1 · Altas nuevas [AUTOMÁTICO] · se dan de alta en el Censo Provincial',
        hr,
        rs(rep.altasGen),
      ),
      (
        'PROVINCIAL 2 · Solo en el Provincial, no están en el Censo Nuevo [AUTOMÁTICO tras simulación y confirmación] · se quitan del Censo Provincial',
        hp,
        ps(rep.genMissing),
      ),
      (
        'PROVINCIAL 3 · El Censo Nuevo los sitúa en AGS Sur [SOLO INFORMA] · no se mueve a nadie',
        const ['Nombre', 'Centro', 'Empresa'],
        [for (final s in rep.provinciaEnAgs) _cut(s, ' · ', 3)],
      ),
      (
        'DATOS 1 · DNI vacío [AUTOMÁTICO] · se copia el DNI del Censo Nuevo',
        hd,
        dnis(rep.dniFills),
      ),
      (
        'DATOS 2 · DNI distinto del que ya tenemos [REVISAS TÚ] · no se cambia hasta que confirmes',
        hd,
        dnis(rep.dniCambios),
      ),
      (
        'DATOS 3 · Teléfono vacío [AUTOMÁTICO] · se copia el teléfono del Censo Nuevo',
        const ['Nombre', 'DNI', 'Teléfono nuevo', 'Centro'],
        [
          for (final x in rep.phoneFills)
            [x.person.name, _d(x.person.dni), x.value, _c(x.person)],
        ],
      ),
      (
        'DATOS 4 · Centro vacío [AUTOMÁTICO] · solo se rellena si el centro actual está vacío; nunca se cambia uno que ya existe',
        const ['Nombre', 'DNI', 'Teléfono', 'Centro nuevo'],
        [
          for (final x in rep.centerFills)
            [x.person.name, _d(x.person.dni), _t(x.person.phone), x.value],
        ],
      ),
      (
        'DATOS 5 · Centro vacío y el del Censo Nuevo no es de AGS Sur [REVISAS TÚ] · no se rellena',
        const ['Nombre', 'DNI', 'Teléfono', 'Centro en archivo'],
        [
          for (final x in rep.centerReview)
            [x.person.name, _d(x.person.dni), _t(x.person.phone), x.value],
        ],
      ),
      (
        'DATOS 6 · Mismo teléfono y nombre distinto [REVISAS TÚ] · puede ser otra persona',
        const ['En nuestro censo', 'En el Censo Nuevo'],
        [for (final s in rep.dudosos) _cut(s, '  ↔  ', 2)],
      ),
      (
        'DATOS 7 · Alta nueva con el nombre de alguien que ya tenemos, pero otro DNI [SOLO INFORMA] · no se toca',
        const ['Nombre', 'DNI archivo', 'Ya en', 'DNI en censo'],
        [for (final s in rep.mismoNombre) _avisoNombre(s)],
      ),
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
        '${_summary(rep)}\n$_legend',
        _secs(rep),
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo crear el PDF: $e');
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

  Widget _tile(String title, List<List<String>> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    const cap = 200;
    return ExpansionTile(
      title: Text(
        '$title · ${rows.length}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      children: [
        for (final r in rows.take(cap))
          ListTile(dense: true, title: Text(r.join(' · '))),
        if (rows.length > cap)
          ListTile(
            dense: true,
            title: Text('… y ${rows.length - cap} más (todas en el PDF)'),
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
      appBar: AppBar(title: const Text('Sincronizar con el Censo Nuevo')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Elige el Censo Nuevo de la carpeta de Drive. Se compara con '
                'el Censo AGS Sur y el Censo Provincial por DNI y, si no, por '
                'teléfono y nombre. Simulación: no se modifica nada.',
              ),
              const SizedBox(height: 8),
              const Text(_legend, style: TextStyle(fontSize: 12)),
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
                for (final s in _secs(rep)) _tile(s.$1, s.$3),
              ],
            ],
          ),
        ),
      ),
    );
  }
}