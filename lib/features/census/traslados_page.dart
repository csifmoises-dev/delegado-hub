// lib/features/census/traslados_page.dart
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_person.dart';
import 'ope_reader.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';
import 'traslados_aplicar.dart';
import 'traslados_destinos.dart';
import 'traslados_matcher.dart';

class TrasladosPage extends ConsumerStatefulWidget {
  const TrasladosPage({super.key, this.ope = false});

  /// true = listados de OPE; false = traslados.
  final bool ope;

  @override
  ConsumerState<TrasladosPage> createState() => _TrasladosPageState();
}

class _TrasladosPageState extends ConsumerState<TrasladosPage> {
  final _files = <String, int>{};
  final _rows = <TrasladoRow>[];
  TrasladoReport? _report;
  TrasladoDiag? _diag;
  List<TrasladoHit> _dud = [];
  List<String> _centros = [];
  bool _busy = false;
  String? _error;

  List<Map<String, String>>? _drive;
  Map<String, Map<String, dynamic>> _marcas = {};
  final _cargados = <String, Map<String, String>>{};

  Map<String, dynamic>? _marca(Map<String, String> f) {
    final m = _marcas[f['id']];
    return m != null && m['updated'] == f['updated'] ? m : null;
  }

  String _textoMarca(Map<String, dynamic> m) {
    final n = m['pendientes'] ?? 0;
    return 'Sincronizado el ${m['fecha']}${n == 0 ? '' : ' · $n pendientes'}';
  }

  Future<void> _marcar(int pendientes) async {
    try {
      for (final f in _cargados.values) {
        await marcaSyncProxy(f['id'] ?? '', f['updated'] ?? '', pendientes);
      }
      final m = await fetchMarcasProxy();
      if (mounted) setState(() => _marcas = m);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'No se pudo guardar la marca: $e');
      }
    }
  }

  Future<bool> _repetir(List<Map<String, String>> list) async {
    final ya = [
      for (final f in list)
        if (_marca(f) != null) '${f['name']}: ${_textoMarca(_marca(f)!)}',
    ];
    if (ya.isEmpty) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ya sincronizado'),
        content: Text('${ya.join('\n')}\n\n¿Cargarlo otra vez?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Cargar'),
          ),
        ],
      ),
    );
    return ok == true;
  }
  String? _driveError;
  bool _driveBusy = false;

  @override
  void initState() {
    super.initState();
    trasladosSkipped = 0;
    opeSinReconocer.clear();
    Future.microtask(_loadList);
  }

  String get _carpeta => widget.ope ? 'opes' : 'traslados';

  List<TrasladoRow> _leer(Uint8List b) =>
      widget.ope ? readOpe(b) : readTraslados(b);

  Future<void> _loadList() async {
    setState(() {
      _driveBusy = true;
      _driveError = null;
    });
    try {
      final l = await fetchCarpetaProxy(_carpeta);
      if (mounted) setState(() => _drive = l);
      final m = await fetchMarcasProxy();
      if (mounted) setState(() => _marcas = m);
    } catch (e) {
      if (mounted) {
        setState(() => _driveError = 'No se pudo leer la carpeta de Drive: $e');
      }
    } finally {
      if (mounted) setState(() => _driveBusy = false);
    }
  }

  Future<void> _fromDrive(List<Map<String, String>> list) async {
    if (!await _repetir(list) || !mounted) return;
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
        final rows = _leer(
          await fetchArchivoProxy(_carpeta, f['id'] ?? ''),
        );
        if (rows.isEmpty) {
          avisos.add('$name: sin filas válidas.');
          continue;
        }
        _files[name] = rows.length;
        _cargados[name] = f;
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
        final rows = _leer(await file.readAsBytes());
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
    final rep = analyzeTraslados(_rows, ags, gen);
    // En OPE no interesan los destinos de otra provincia.
    _report = widget.ope
        ? TrasladoReport(
            hits: [
              for (final h in rep.hits)
                if (h.kind != TrasladoKind.agsAProvincia &&
                    h.kind != TrasladoKind.provAProvincia)
                  h,
            ],
            notFound: rep.notFound,
            ambiguous: rep.ambiguous,
            agsSinDni: rep.agsSinDni,
          )
        : rep;
    _dud = hitsDudosos(
      widget.ope
          ? [for (final r in _rows) if (r.code.startsWith('8')) r]
          : _rows,
      ags,
      gen,
    );
    _centros = {
      ...trasladosHospitales,
      for (final p in ags) p.get(CensusKeys.center).trim().toUpperCase(),
    }.where((c) => c.isNotEmpty && c != 'DESEMPLEADOS' && c != 'JUBILADOS').toList()
      ..sort();
    _diag = diagnoseTraslados(
      widget.ope
          ? [for (final r in _rows) if (r.code.startsWith('8')) r]
          : _rows,
      ags,
      gen,
    );
  }

  void _clear() => setState(() {
    _files.clear();
    _cargados.clear();
    _rows.clear();
    trasladosSkipped = 0;
    opeSinReconocer.clear();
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
              leading: _marca(f) == null
                  ? const Icon(Icons.table_chart)
                  : const Icon(Icons.check_circle, color: Colors.green),
              title: Text(f['name'] ?? ''),
              subtitle: Text(
                _marca(f) == null
                    ? '${f['tipo'] ?? ''} · ${f['updated'] ?? ''}'
                    : _textoMarca(_marca(f)!),
              ),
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
      appBar: AppBar(
        title: Text(widget.ope ? 'Sincronizar OPE' : 'Sincronizar traslados'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.ope
                    ? 'Listados de OPE (.xlsx). Se cruzan por nombre y 4 dígitos del DNI. No se escribe nada sin confirmar.'
                    : 'Adjunta los listados de traslados (.xlsx, uno por grupo '
                'profesional). Se cruzan por nombre y 4 dígitos del DNI con '
                'AGS Sur y Provincial. No se escribe nada sin confirmar.',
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
              if (opeSinReconocer.isNotEmpty)
                ExpansionTile(
                  title: Text(
                    'Centros sin reconocer · ${opeSinReconocer.length}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  children: [
                    for (final c in opeSinReconocer.entries)
                      ListTile(dense: true, title: Text('${c.key} · ${c.value}')),
                  ],
                ),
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
                        'Dudosos: mismos apellidos y DNI · ${_diag!.dniSinNombre.length}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      children: [
                        for (final s in _diag!.dniSinNombre)
                          ListTile(dense: true, title: Text(s)),
                      ],
                    ),
                ],
                ..._fijo(rep),
                ..._groups(rep),
                TrasladosAplicar(
                  key: const ValueKey('aplicar'),
                  report: rep,
                  dudosos: _dud,
                  centros: _centros,
                  ope: widget.ope,
                  onDone: (pendientes) async {
                    await _marcar(pendientes);
                    for (final s in censusSources) {
                      ref.invalidate(censusProviderFor(s));
                    }
                    await _recalc();
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
