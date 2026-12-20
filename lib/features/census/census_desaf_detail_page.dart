// lib/features/census/census_desaf_detail_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_desaf.dart';
import 'census_form_widgets.dart';
import 'census_lists.dart';
import 'census_options.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_source.dart';

class CensusDesafDetailPage extends ConsumerStatefulWidget {
  const CensusDesafDetailPage({super.key, required this.person});

  final CensusPerson person;

  @override
  ConsumerState<CensusDesafDetailPage> createState() =>
      _CensusDesafDetailPageState();
}

class _CensusDesafDetailPageState extends ConsumerState<CensusDesafDetailPage> {
  late String _center = widget.person.get(CensusKeys.center);
  Map<String, List<String>> _saved = {};
  bool _busy = false;
  String? _error;

  CensusSource get _ags => censusSources.first;
  CensusSource get _gen => censusSources.last;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(censusProviderFor(_ags).notifier).autoLoad(),
    );
    loadSavedLists(_ags.sheetId).then((m) {
      if (mounted) setState(() => _saved = m);
    });
  }

  List<String> _centerOptions() {
    final people = ref.read(censusProviderFor(_ags)).people;
    return mergeOptions(
      optionsFor(people, CensusKeys.center),
      _saved[CensusKeys.center] ?? const [],
    );
  }

  Future<void> _recover() async {
    final centro = _center.trim();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recuperar'),
        content: Text(
          '¿Recuperar a ${widget.person.name}?\n\n'
          'Centro: ${centro.isEmpty ? '(el que tenía)' : centro}\n'
          'Vuelve siempre al censo provincial. Si el centro es del área, '
          'también al AGS Sur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Recuperar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    final notifier = ref.read(censusProviderFor(_ags).notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final avisos = await notifier.recuperarPersona(widget.person, centro);
      ref.read(censusProviderFor(_gen).notifier).loadFromGoogle();
      ref.invalidate(desafiliadosProvider);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Resultado'),
          content: SingleChildScrollView(
            child: Text(avisos.isEmpty ? 'Recuperado.' : avisos.join('\n\n')),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No se pudo recuperar: $e';
      });
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar definitivamente'),
        content: Text(
          '¿Eliminar definitivamente a ${widget.person.name}?\n\n'
          'Se borra de TODO: AGS Sur, censo general, desafiliados, '
          'contactos y agenda. No se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar definitivamente'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final notifier = ref.read(censusProviderFor(_ags).notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final avisos = await notifier.deletePerson(widget.person);
      ref.read(censusProviderFor(_gen).notifier).loadFromGoogle();
      ref.invalidate(desafiliadosProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            avisos.isEmpty ? 'Eliminado' : 'Eliminado. ${avisos.join(' ')}',
          ),
        ),
      );
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No se pudo eliminar: $e';
      });
    }
  }

  static const _provincias = {
    'Almería': 'ALMERIA',
    'Cádiz': 'CADIZ',
    'Córdoba': 'CORDOBA',
    'Granada': 'GRANADA',
    'Huelva': 'HUELVA',
    'Jaén': 'JAEN',
    'Málaga': 'MALAGA',
    'Fuera de Andalucía': 'FUERA DE ANDALUCIA',
  };

  Future<void> _reclassify() async {
    final otra = esOtraProvincia(widget.person);
    final opciones = <(String, String, String)>[
      if (otra) ('Desafiliado', 'DESAFILIADO', ''),
      ('Afiliado otra provincia (sin provincia)', 'OTRA_PROVINCIA', ''),
      for (final e in _provincias.entries)
        ('Afiliado otra provincia: ${e.key}', 'OTRA_PROVINCIA', e.value),
    ];
    final elegido = await showDialog<(String, String, String)>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pasar a…'),
        children: [
          for (final o in opciones)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, o),
              child: Text(o.$1),
            ),
        ],
      ),
    );
    if (elegido == null || !mounted) return;
    final nav = Navigator.of(context);
    final notifier = ref.read(censusProviderFor(_ags).notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final avisos = await notifier.reclasificarPersona(
        widget.person,
        elegido.$2,
        elegido.$3,
      );
      ref.invalidate(desafiliadosProvider);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Resultado'),
          content: SingleChildScrollView(
            child: Text(avisos.isEmpty ? 'Cambiado.' : avisos.join('\n\n')),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No se pudo cambiar: $e';
      });
    }
  }

  Widget _row(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text('$label: $value'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = widget.person;
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CensusSection(
                title: esOtraProvincia(p)
                    ? 'Afiliado otra provincia (solo lectura)'
                    : 'Desafiliado (solo lectura)',
                children: [
                  _row('DNI', p.dni),
                  _row('Validez del DNI', p.get(CensusKeys.dniValid)),
                  _row('Teléfono', p.phone),
                  _row('Correo', p.email),
                  _row('Categoría', p.get(CensusKeys.category)),
                  _row('Secundarias', p.get(CensusKeys.categoryExtra)),
                  _row('Vinculación', p.get(CensusKeys.link)),
                  _row('Servicio', p.get(CensusKeys.service)),
                  _row('Fecha de baja', p.get(CensusKeys.bajaDate)),
                  _row('Motivo', p.get(CensusKeys.bajaReason)),
                  _row('Provincia', provinciaDe(p)),
                ],
              ),
              CensusSection(
                title: 'Al recuperar',
                children: [
                  CensusOptionField(
                    label: 'Centro de trabajo',
                    value: _center,
                    options: _centerOptions(),
                    allowNew: true,
                    onChanged: (v) => setState(() => _center = v),
                  ),
                  const Text(
                    'Si el centro es del área vuelve al AGS Sur y al '
                    'provincial; si no, solo al provincial.',
                  ),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: cs.error)),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('Eliminar definitivamente'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _reclassify,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Cambiar de grupo o provincia'),
                ),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _recover,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore),
                label: const Text('Recuperar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
