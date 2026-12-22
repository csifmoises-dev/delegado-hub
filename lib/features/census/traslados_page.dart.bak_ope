// lib/features/census/traslados_page.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';
import 'traslados_matcher.dart';

class TrasladosPage extends ConsumerStatefulWidget {
  const TrasladosPage({super.key});

  @override
  ConsumerState<TrasladosPage> createState() => _TrasladosPageState();
}

class _TrasladosPageState extends ConsumerState<TrasladosPage> {
  final _files = <String, int>{};
  final _rows = <TrasladoRow>[];
  TrasladoReport? _report;
  TrasladoDiag? _diag;
  bool _busy = false;
  String? _error;

  List<Map<String, String>>? _drive;
  String? _driveError;
  bool _driveBusy = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadList);
  }

  Future<void> _loadList() async {
    setState(() {
      _driveBusy = true;
      _driveError = null;
    });
    try {
      final l = await fetchCarpetaProxy('traslados');
      if (mounted) setState(() => _drive = l);
    } catch (e) {
      if (mounted) {
        setState(() => _driveError = 'No se pudo leer la carpeta de Drive: $e');
      }
    } finally {
      if (mounted) setState(() => _driveBusy = false);
    }
  }

  Future<void> _fromDrive(List<Map<String, String>> list) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final avisos = <String>[];
    try {
      for (final f in list) {
        final name = f['name'] ?? '';
        if (_files.containsKey(name)) {
          avisos.add('$name: ya estaba cargado.');
          continue;
        }
        final rows = readTraslados(
          await fetchArchivoProxy('traslados', f['id'] ?? ''),
        );
        if (rows.isEmpty) {
          avisos.add('$name: sin filas válidas.');
          continue;
        }
        _files[name] = rows.length;
        _rows.addAll(rows);
      }
      if (avisos.isNotEmpty) _error = avisos.join('\n');
      if (_files.isNotEmpty) await _recalc();
    } catch (e) {
      _error = 'No se pudo leer el archivo: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (result.isEmpty) return;
      final avisos = <String>[];
      for (final file in result) {
        if (_files.containsKey(file.name)) {
          avisos.add('${file.name}: ya estaba cargado.');
          continue;
        }
        final rows = readTraslados(await file.readAsBytes());
        if (rows.isEmpty) {
          avisos.add('${file.name}: sin filas válidas.');
          continue;
        }
        _files[file.name] = rows.length;
        _rows.addAll(rows);
      }
      if (avisos.isNotEmpty) _error = avisos.join('\n');
      if (_files.isEmpty) return;
      await _recalc();
    } catch (e) {
      _error = 'No se pudo leer el archivo: $e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recalc() async {
    final src = censusSources;
    await ref.read(censusProviderFor(src.first).notifier).autoLoad();
    await ref.read(censusProviderFor(src.last).notifier).autoLoad();
    final ags = ref.read(censusProviderFor(src.first)).people;
    final gen = ref.read(censusProviderFor(src.last)).people;
    if (ags.isEmpty || gen.isEmpty) {
      _error = 'No se pudieron cargar los censos.';
      return;
    }
    _report = analyzeTraslados(_rows, ags, gen);
    _diag = diagnoseTraslados(_rows, ags, gen);
  }

  void _clear() => setState(() {
    _files.clear();
    _rows.clear();
    trasladosSkipped = 0;
    _report = null;
    _diag = null;
    _error = null;
  });

  List<Widget> _fijo(TrasladoReport rep) {
    final list = [
      for (final h in rep.hits)
        if (!h.partial &&
            h.kind != TrasladoKind.desempleadoAgs &&
            h.person.get(CensusKeys.link).trim().toUpperCase() != 'FIJO')
          h,
    ];
    if (list.isEmpty) return [];
    return [
      ExpansionTile(
        title: Text(
          'Vinculación a cambiar a FIJO · ${list.length}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        children: [
          for (final h in list)
            ListTile(
              dense: true,
              title: Text(h.person.name),
              subtitle: Text(
                'ahora: ${h.person.get(CensusKeys.link).trim().isEmpty ? '(vacía)' : h.person.get(CensusKeys.link)} → FIJO',
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _groups(TrasladoReport rep) {
    final out = <Widget>[];
    for (final k in TrasladoKind.values) {
      final list = [
        for (final h in rep.hits)
          if (h.kind == k) h,
      ];
      if (list.isEmpty) continue;
      out.add(
        ExpansionTile(
          initiallyExpanded: false,
          title: Text(
            '${kindLabel(k)} · ${list.length}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          children: [
            for (final h in list)
              ListTile(
                dense: true,
                title: Text(h.person.name),
                subtitle: Text(
                  '${h.row.sheet} · ahora: '
                  '${h.person.get(CensusKeys.center)} → ${h.row.destName}'
                  '${h.partial ? ' · nombre parcial (~)' : ''}',
                ),
              ),
          ],
        ),
      );
    }
    return out;
  }

  Widget _folder(ColorScheme cs) {
    final files = _drive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Listados de la carpeta de Drive (el más reciente arriba)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (files != null && files.isNotEmpty)
              TextButton(
                onPressed: _busy ? null : () => _fromDrive(files),
                child: const Text('Cargar todos'),
              ),
            IconButton(
              tooltip: 'Actualizar lista',
              onPressed: (_driveBusy || _busy) ? null : _loadList,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (_driveBusy)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_driveError != null)
          Text(_driveError!, style: TextStyle(color: cs.error)),
        if (files != null && files.isEmpty)
          const Text('La carpeta no tiene archivos Excel ni Google Sheets.'),
        if (files != null)
          for (final f in files)
            ListTile(
              dense: true,
              leading: const Icon(Icons.table_chart),
              title: Text(f['name'] ?? ''),
              subtitle: Text('${f['tipo'] ?? ''} · ${f['updated'] ?? ''}'),
              onTap: _busy ? null : () => _fromDrive([f]),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rep = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronizar traslados')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Adjunta los listados de traslados (.xlsx, uno por grupo '
                'profesional). Se cruzan por nombre y 4 dígitos del DNI con '
                'AGS Sur y Provincial. Simulación: no se modifica nada.',
              ),
              const SizedBox(height: 12),
              _folder(cs),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _add,
                    icon: const Icon(Icons.attach_file),
                    label: const Text('Adjuntar listado'),
                  ),
                  const SizedBox(width: 8),
                  if (_files.isNotEmpty)
                    TextButton(
                      onPressed: _busy ? null : _clear,
                      child: const Text('Vaciar'),
                    ),
                ],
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
              for (final e in _files.entries)
                Text('• ${e.key}: ${e.value} filas'),
              if (rep != null) ...[
                const Divider(height: 24),
                Text(
                  'Filas: ${_rows.length} · Sin leer: $trasladosSkipped · Coinciden: ${rep.hits.length} · '
                  'No están en nuestros censos: ${rep.notFound} · '
                  'Ambiguas: ${rep.ambiguous}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (_diag != null) ...[
                  Text(
                    'Censo con DNI cruzable · AGS Sur: ${_diag!.agsConDni} de ${_diag!.agsTotal} · '
                    'Provincial: ${_diag!.genConDni} de ${_diag!.genTotal}',
                  ),
                  if (_diag!.dniSinNombre.isNotEmpty)
                    ExpansionTile(
                      title: Text(
                        'DNI coincide pero el nombre no · ${_diag!.dniSinNombre.length}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      children: [
                        for (final s in _diag!.dniSinNombre.take(40))
                          ListTile(dense: true, title: Text(s)),
                      ],
                    ),
                ],
                ..._fijo(rep),
                ..._groups(rep),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
