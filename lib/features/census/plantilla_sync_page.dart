// lib/features/census/plantilla_sync_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';
import 'plantilla_page.dart';
import 'plantilla_pasar.dart';
import 'plantilla_pdf.dart';
import 'plantilla_revisar_page.dart';

class PlantillaSyncPage extends ConsumerStatefulWidget {
  const PlantillaSyncPage({super.key});

  @override
  ConsumerState<PlantillaSyncPage> createState() => _PlantillaSyncPageState();
}

class _PlantillaSyncPageState extends ConsumerState<PlantillaSyncPage> {
  List<Map<String, String>> _files = [];
  bool _busy = false;
  String? _error;
  int? _sel;
  List<List<String>> _entran = [];
  List<List<String>> _salen = [];
  List<List<String>> _cambian = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadList);
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } catch (e) {
      _error = '$e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadList() => _run(() async {
    _sel = null;
    _files = await fetchCarpetaProxy('plantilla');
  });

  Map<String, PlantillaRow> _porClave(List<PlantillaRow> rows) => {
    for (final r in rows) plantillaKey(r): r,
  };

  String _datos(PlantillaRow r) =>
      '${r.center} · ${r.link} · ${r.pct == null ? '' : '${r.pct}%'}';

  List<String> _fila(PlantillaRow r) => [r.name, r.dni, _datos(r)];

  Future<void> _compare(int i) => _run(() async {
    _sel = null;
    final rows = readPlantilla(
      await fetchArchivoProxy('plantilla', _files[i]['id'] ?? ''),
    );
    if (rows.isEmpty) {
      throw StateError('${_files[i]['name']} no tiene filas válidas.');
    }
    final nuevo = _porClave(rows);
    final base = await fetchPlantillaBaseProxy();
    final viejo = _porClave(readPlantilla(base.bytes));
    _entran = [
      for (final e in nuevo.entries)
        if (!viejo.containsKey(e.key)) _fila(e.value),
    ];
    _salen = [
      for (final e in viejo.entries)
        if (!nuevo.containsKey(e.key)) _fila(e.value),
    ];
    _cambian = [
      for (final e in nuevo.entries)
        if (viejo[e.key] != null && _datos(viejo[e.key]!) != _datos(e.value))
          [
            e.value.name,
            e.value.dni,
            '${_datos(viejo[e.key]!)}  →  ${_datos(e.value)}',
          ],
    ];
    _sel = i;
  });

  Future<void> _actualizar() async {
    final f = _files[_sel!];
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Actualizar plantilla'),
        content: Text(
          'La hoja base se sobrescribirá con ${f['name']}.\n'
          'Entran ${_entran.length}, ya no están ${_salen.length}, '
          'cambian ${_cambian.length}.\n'
          'Los que casen con seguridad pasan al AGS Sur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      await actualizarPlantillaProxy(f['id'] ?? '');
      if (!mounted) return;
      ref.invalidate(plantillaProvider);
      await _pasarSeguros();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PlantillaPage()),
      );
    });
  }

  /// Pasa al AGS Sur a quien casa con seguridad; las dudas quedan en Revisar.
  Future<void> _pasarSeguros() async {
    final sub = ref.listenManual(plantillaRevisarProvider, (a, b) {});
    try {
      final data = await ref.read(plantillaProvider.future);
      if (data.aviso.isNotEmpty) {
        throw StateError(
          'Plantilla actualizada, pero no se pasa nadie al AGS Sur.${data.aviso}',
        );
      }
      final dudas = await ref.read(plantillaRevisarProvider.future);
      if (!mounted) return;
      final lista = porPasar(
        data,
        ref.read(censusProviderFor(censusSources.first)).people,
        {for (final c in dudas) c.key},
      );
      if (lista.isEmpty) return;
      final escrito = await pasarAlAgs(context, [
        for (final x in lista) x.envio,
      ]);
      if (escrito && mounted) {
        for (final s in censusSources) {
          await ref.read(censusProviderFor(s).notifier).loadFromGoogle();
        }
        ref.invalidate(plantillaProvider);
      }
    } finally {
      sub.close();
    }
  }

  Future<void> _pdf() => _run(() async {
    await exportPlantillaPdf(
      'Cambios de plantilla',
      const ['Tipo', 'Nombre', 'DNI', 'Centro, vinculación y jornada'],
      [
        for (final r in _entran) ['ENTRA', ...r],
        for (final r in _salen) ['YA NO ESTÁ', ...r],
        for (final r in _cambian) ['CAMBIA', ...r],
      ],
    );
  });

  Widget _grupo(String titulo, List<List<String>> l) => ExpansionTile(
    title: Text(
      '$titulo · ${l.length}',
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    children: [
      for (final r in l.take(200))
        ListTile(
          dense: true,
          title: Text(r[0]),
          subtitle: Text('${r[1]} · ${r[2]}'),
        ),
      if (l.length > 200)
        ListTile(title: Text('… y ${l.length - 200} más (todas en el PDF)')),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronizar plantilla')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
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
                    onPressed: _busy ? null : _loadList,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              for (var i = 0; i < _files.length; i++)
                ListTile(
                  dense: true,
                  selected: _sel == i,
                  leading: const Icon(Icons.table_chart),
                  title: Text(_files[i]['name'] ?? ''),
                  subtitle: Text(_files[i]['updated'] ?? ''),
                  onTap: _busy ? null : () => _compare(i),
                ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_sel != null) ...[
                const Divider(height: 24),
                _grupo('Entran', _entran),
                _grupo('Ya no están', _salen),
                _grupo('Cambian', _cambian),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF de los cambios'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _busy ? null : _actualizar,
                  icon: const Icon(Icons.sync),
                  label: const Text('Actualizar plantilla'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
