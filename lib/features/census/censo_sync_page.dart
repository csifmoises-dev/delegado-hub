// lib/features/census/censo_sync_page.dart
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'censo_sync.dart';
import 'censo_sync_pdf.dart';
import 'census_bajas_gen.dart';
import 'census_desaf.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';

/// (título, cabeceras, filas)
typedef _Sec = (String, List<String>, List<List<String>>);

const _legend =
    'AUTOMÁTICO = se aplicará solo (siempre tras simulación y confirmación) · '
    'REVISAR = no se hace nada hasta que decidas · '
    'SOLO INFORMA = no se toca. Lo que se aplique a una persona de AGS Sur '
    'se aplica también en el Provincial.';

class CensoSyncPage extends ConsumerStatefulWidget {
  const CensoSyncPage({super.key});

  @override
  ConsumerState<CensoSyncPage> createState() => _CensoSyncPageState();
}

class _CensoSyncPageState extends ConsumerState<CensoSyncPage> {
  SyncReport? _report;
  Uint8List? _bytes;
  bool _soloRevisar = false;
  String? _fileName;
  String? _error;
  bool _busy = false;
  bool _pdfBusy = false;
  bool _syncBusy = false;
  String _syncMsg = '';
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
    _bytes = bytes;
    _soloRevisar = false;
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
    var desaf = const <CensusPerson>[];
    try {
      desaf = await ref.read(desafiliadosProvider.future);
    } catch (_) {}
    var bajasGen = const <CensusPerson>[];
    try {
      ref.invalidate(bajasGenProvider);
      bajasGen = await ref.read(bajasGenProvider.future);
    } catch (_) {}
    _report = analyzeCensoSync(rows, ags, gen, desaf: desaf, bajasGen: bajasGen);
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
    final lista = <_Sec>[
      (
        'AGS SUR 1 · Altas nuevas [AUTOMÁTICO] · se dan de alta en el Censo AGS Sur y en el Provincial',
        hr,
        rs(rep.altasAgs),
      ),
      (
        'AGS SUR 2 · Altas de jubilados [AUTOMÁTICO] · se dan de alta en JUBILADOS (AGS Sur de Sevilla) y en el Provincial',
        hr,
        rs(rep.altasJub),
      ),
      (
        'PRIORITARIO · AGS SUR 3 · Posibles desafiliados: LLAMAR Y PREGUNTAR [REVISAS TÚ] · no están en el Censo Nuevo · no se hace nada hasta que elijas: sigue, otra provincia o desafiliado',
        hp,
        ps(rep.agsPosibles),
      ),
      (
        'AGS SUR 4 · Altas recientes (después del 9-12) o sin DNI [REVISAS TÚ] · revisar con los compañeros: son altas que deberían aparecer; no se tocan ni se quitan del Provincial',
        const ['Nombre', 'DNI', 'Teléfono', 'Centro', 'Fecha alta'],
        [
          for (final p in rep.agsNoEval)
            [
              p.name,
              _d(p.dni),
              _t(p.phone),
              _c(p),
              (p.values['FECHA ALTA'] ?? '').isEmpty
                  ? '(sin fecha)'
                  : p.values['FECHA ALTA']!,
            ],
        ],
      ),
      (
        'AGS SUR 5 · Se fueron al Rocío [AUTOMÁTICO] · salen del AGS Sur (Otra área de Sevilla, H. VIRGEN DEL ROCIO) y siguen en el Provincial; no se dan de alta',
        const [
          'Nombre',
          'DNI',
          'Teléfono',
          'Estado',
          'Motivo',
          'Centro en Censo Nuevo',
        ],
        [
          for (final x in rep.bajasEnArchivo)
            [
              x.person.name,
              _d(x.person.dni),
              _t(x.person.phone),
              x.person.values['ESTADO'] ?? '',
              x.person.values['MOTIVO BAJA'] ?? '',
              x.row.center.isEmpty ? '(sin centro)' : x.row.center,
            ],
        ],
      ),
      (
        'AGS SUR 6 · Ya están en No afiliados Sevilla y en el Censo Nuevo [SOLO INFORMA] · no se dan de alta ni se tocan',
        const ['Nombre', 'DNI', 'Teléfono', 'Motivo', 'Centro en Censo Nuevo'],
        [
          for (final x in rep.enNoAfiliados)
            [
              x.person.name,
              _d(x.person.dni),
              _t(x.person.phone),
              x.person.get(CensusKeys.bajaReason),
              x.row.center.isEmpty ? '(sin centro)' : x.row.center,
            ],
        ],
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
        'DATOS 4 · Centro vacío (solo AGS Sur) [REVISAS TÚ] · solo se rellena si el centro actual está vacío; nunca se cambia uno que ya existe',
        const ['Nombre', 'DNI', 'Teléfono', 'Centro nuevo'],
        [
          for (final x in rep.centerFills)
            [x.person.name, _d(x.person.dni), _t(x.person.phone), x.value],
        ],
      ),
      (
        'DATOS 5 · Centro vacío que no se rellena solo (centro no reconocido o desempleado) [REVISAS TÚ]',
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
        'DATOS 7 · Mismo nombre que alguien que ya tenemos, pero otro DNI [REVISAS TÚ] · no se da de alta hasta que mires si es la misma persona',
        const ['Nombre', 'DNI archivo', 'Ya en', 'DNI en censo'],
        [for (final s in rep.mismoNombre) _avisoNombre(s)],
      ),
      (
        'VUELVEN',
        const ['Nombre', 'DNI', 'Teléfono', 'Grupo', 'Centro en Censo Nuevo'],
        [
          for (final x in rep.enNoAfiliados)
            if (centroEsAgsSur(x.row.center))
              [
                x.person.name,
                _d(x.person.dni),
                _t(x.person.phone),
                esOtraProvincia(x.person) ? 'Otra provincia' : 'Desafiliado',
                x.row.center,
              ],
        ],
      ),
    ];
    final vis = [
      for (final x in lista)
        if (!x.$1.startsWith('PROVINCIAL 3') && !x.$1.startsWith('DATOS 7')) x,
    ];
    // (prefijo interno, título que se ve). El orden de esta lista es el del informe.
    // Lo que no está aquí no se muestra (AGS SUR 5, PROVINCIAL 3, DATOS 5 y DATOS 7).
    const orden = <(String, String)>[
      ('PRIORITARIO', 'CENSO AGS SUR: DESAFILIADOS O TRASLADOS (REVISAR) · llamar y preguntar'),
      ('AGS SUR 4', 'CENSO AGS SUR: ALTAS RECIENTES APP. CONFIRMAR SU AFILIACION (REVISAR)'),
      ('VUELVEN', 'CENSO AGS SUR: DESAFILIADOS QUE VUELVEN A AFILIARSE (REVISAR) · revisar y recuperar desde la app (No afiliados Sevilla > Recuperar)'),
      ('DATOS 2', 'DATOS ERRONEOS: DNI DISTINTO (REVISAR)'),
      ('DATOS 4', 'DATOS ERRONEOS: CENTRO VACIO (REVISAR)'),
      ('AGS SUR 1', 'CENSO AGS SUR: ALTAS NUEVAS (AUTOMATICO) · en AGS Sur y en el Provincial'),
      ('AGS SUR 2', 'CENSO AGS SUR: ALTAS DE JUBILADOS (AUTOMATICO) · en JUBILADOS y en el Provincial'),
      ('PROVINCIAL 1', 'PROVINCIAL: ALTAS NUEVAS (AUTOMATICO)'),
      ('PROVINCIAL 2', 'PROVINCIAL: BAJAS (AUTOMATICO) · pasan a Afiliados otra provincia'),
      ('DATOS 1', 'RELLENO DE DATOS: DNI (AUTOMATICO)'),
      ('DATOS 3', 'RELLENO DE DATOS: TELEFONO (AUTOMATICO)'),
    ];
    return [
      for (final o in orden)
        for (final x in vis)
          if (x.$1.startsWith(o.$1)) (o.$2, x.$2, x.$3),
    ];
  }

  Future<void> _mostrar(String titulo, String texto) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(child: Text(texto)),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Aceptar'),
        ),
      ],
    ),
  );

  Map<String, String> _row(SyncRow r) => {
    'dni': r.dni,
    'tel': r.phone,
    'name': r.name,
    'centro': r.center,
    'empresa': r.company,
    'email': r.email,
    'categoria': r.category,
    'grupo': r.group,
    'subgrupo': r.subgroup,
  };

  Future<void> _sincronizar(SyncReport rep) async {
    final id = censusSources.last.sheetId;
    final pasos = <(String, String, List<Map<String, String>>, int)>[
      ('Altas del AGS Sur', 'altasAgs', [for (final r in rep.altasAgs) _row(r)], 3),
      ('Jubilados del AGS Sur', 'jubAgs', [for (final r in rep.altasJub) _row(r)], 5),
      ('Altas del Provincial', 'altasProv', [for (final r in rep.altasGen) _row(r)], 15),
      (
        'Relleno de DNI',
        'dni',
        [
          for (final x in rep.dniFills)
            {'dni': x.value, 'tel': x.person.phone, 'name': x.person.name},
        ],
        15,
      ),
      (
        'Bajas del Provincial',
        'bajas',
        [
          for (final p in rep.genMissing)
            {'dni': p.dni, 'tel': p.phone, 'name': p.name},
        ],
        10,
      ),
    ];
    final lineas = [
      for (final p in pasos)
        if (p.$3.isNotEmpty) '• ${p.$1}: ${p.$3.length}',
    ];
    if (lineas.isEmpty) {
      await _mostrar('Sincronizar', 'No hay cambios automáticos que aplicar.');
      return;
    }
    final si = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('REALIZAR SINCRONIZACIÓN'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Text(
              'Se van a hacer estos cambios:\n\n${lineas.join('\n')}\n\n'
              'Antes se hace una copia de seguridad de los dos censos. '
              'Lo marcado como REVISAR no se toca.',
            ),
          ),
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
    if (si != true || !mounted) return;
    setState(() {
      _syncBusy = true;
      _syncMsg = 'Copia de seguridad…';
      _error = null;
    });
    final resumen = <String>[];
    final revisar = <String>[];
    var simulado = false;
    try {
      await syncCensoProxy(id, 'copia', const [], simular: false);
      for (final p in pasos) {
        if (p.$3.isEmpty) continue;
        var sin = 0, ya = 0;
        for (var i = 0; i < p.$3.length; i += p.$4) {
          final fin = i + p.$4 > p.$3.length ? p.$3.length : i + p.$4;
          if (mounted) {
            setState(() => _syncMsg = '${p.$1}: $i de ${p.$3.length}…');
          }
          List<String> avisos;
          List<String> rev;
          if (p.$2 == 'bajas') {
            avisos = await bajasGenProxy(id, p.$3.sublist(i, fin), simular: false);
            rev = [
              for (final a in avisos)
                if (a.startsWith('OMITIDA')) a,
            ];
          } else {
            final r = await syncCensoProxy(
              id,
              p.$2,
              p.$3.sublist(i, fin),
              simular: false,
              copia: false,
            );
            avisos = r.avisos;
            rev = r.revisar;
          }
          if (avisos.any((a) => a.contains('SIMULACRO'))) simulado = true;
          final yaEst = rev.where((a) => a.contains('ya está en el')).toList();
          final reales = rev.where((a) => !a.contains('ya está en el')).toList();
          ya += yaEst.length;
          revisar.addAll(reales);
          sin += rev.where((a) => !a.contains('ya está en el')).length;
        }
        resumen.add('${p.$1}: ${p.$3.length} · ya estaban: $ya · sin hacer: $sin');
      }
      ref.invalidate(bajasGenProvider);
      
      
      if (!mounted) return;
      await _mostrar(
        'Resultado',
        '${simulado ? 'EL SCRIPT SIGUE EN SIMULACIÓN: no se ha escrito nada.' : 'Sincronización terminada.'}\n\n'
        '${resumen.join('\n')}'
        '${revisar.isEmpty ? '' : '\n\nSin hacer (revísalos):\n${revisar.take(100).join('\n')}'}',
      );
      if (!simulado && mounted && _bytes != null) {
        setState(() => _syncMsg = 'Recalculando informe…');
        await ref.read(censusProviderFor(censusSources.first).notifier).loadFromGoogle();
        await ref.read(censusProviderFor(censusSources.last).notifier).loadFromGoogle();
        await _analyze(_bytes!, _fileName ?? 'censo');
        if (mounted) setState(() => _soloRevisar = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error =
            'La sincronización se paró: $e. Hecho hasta ahora: ${resumen.join(' | ')}');
      }
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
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
        [for (final s in _secs(rep)) if (!_soloRevisar || s.$1.contains('(REVISAR)')) s],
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
                          : (_soloRevisar ? 'Descargar PDF solo de lo pendiente de revisar' : 'Descargar PDF con todos los listados'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const SizedBox(height: 8),
                if (_soloRevisar) ...[
                  const Text(
                    'Sincronización hecha. Solo se muestra lo que debes REVISAR.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() => _soloRevisar = false),
                      child: const Text('Ver informe completo'),
                    ),
                  ),
                ],
                for (final s in _secs(rep))
                  if (!_soloRevisar || s.$1.contains('(REVISAR)')) _tile(s.$1, s.$3),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: (_pdfBusy || _syncBusy) ? null : () => _sincronizar(rep),
                  icon: const Icon(Icons.sync),
                  label: Text(_syncBusy ? _syncMsg : 'REALIZAR SINCRONIZACIÓN'),
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
    );
  }
}