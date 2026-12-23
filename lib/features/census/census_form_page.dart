import 'census_official.dart';

// lib/features/census/census_form_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_form_widgets.dart';
import 'census_date_input.dart';
import 'census_lists.dart';
import 'census_multi_field.dart';
import 'census_options.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';
import 'save_queue.dart';
import 'traslados_destinos.dart';

String _two(int n) => n.toString().padLeft(2, '0');
String _date(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';
String _stamp(DateTime d) => '${_date(d)} ${_two(d.hour)}:${_two(d.minute)}';

String _last9(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  return d.length >= 9 ? d.substring(d.length - 9) : '';
}

class CensusFormPage extends ConsumerStatefulWidget {
  const CensusFormPage({
    super.key,
    required this.person,
    required this.source,
    this.borrador,
  });

  final CensusPerson person;

  /// Cambios que no se pudieron guardar.
  final Map<String, String>? borrador;
  final CensusSource source;

  @override
  ConsumerState<CensusFormPage> createState() => _CensusFormPageState();
}

class _CensusFormPageState extends ConsumerState<CensusFormPage> {
  static const _selKeys = [
    CensusKeys.category,
    CensusKeys.link,
    CensusKeys.center,
    CensusKeys.service,
    CensusKeys.status,
    CensusKeys.bajaReason,
  ];
  // Valores nuevos que se guardan en la pestaña LISTAS (la categoría no:
  // solo existe la lista oficial de los grupos).
  static const _listKeys = {
    CensusKeys.link,
    CensusKeys.center,
    CensusKeys.service,
  };

  Map<String, List<String>> _agsSaved = const {};
  late final _ini = CensusPerson(
    row: widget.person.row,
    values: {...widget.person.values, ...?widget.borrador},
  );
  late final _name = TextEditingController(text: _ini.name);
  late final _dni = TextEditingController(text: _ini.dni);
  late final _dniValid = TextEditingController(
    text: _ini.get(CensusKeys.dniValid),
  );
  late final _phone = TextEditingController(text: _ini.phone);
  late final _email = TextEditingController(text: _ini.email);
  late final Map<String, String> _sel = {
    for (final k in _selKeys)
      k: (k == CensusKeys.status && _ini.get(k).isEmpty)
          ? 'ACTIVO'
          : _ini.get(k),
  };
  late List<String> _extra = [..._ini.secondary];
  late String _bajaDate = _ini.get(CensusKeys.bajaDate);
  String _tipoBaja = '';
  String _bajaCentro = '';
  Map<String, List<String>> _saved = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.borrador != null) {
      Future.microtask(
        () => ref.read(censusProviderFor(widget.source).notifier).autoLoad(),
      );
    }
    if (!_isSmall) {
      Future.microtask(
        () => ref
            .read(censusProviderFor(censusSources.first).notifier)
            .autoLoad(),
      );
    }
    if (!_isSmall) {
      loadSavedLists(censusSources.first.sheetId).then((m) {
        if (mounted) setState(() => _agsSaved = m);
      });
    }
    loadSavedLists(widget.source.sheetId).then((m) {
      if (mounted) setState(() => _saved = m);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _dni.dispose();
    _dniValid.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  List<CensusPerson> get _people =>
      ref.read(censusProviderFor(widget.source)).people;

  bool get _isSmall => widget.source.sheetId == censusSources.first.sheetId;

  bool get _hasDniValid =>
      widget.person.values.containsKey(CensusKeys.dniValid);

  /// Lista oficial de categorías (los grupos). Vacía si no ha llegado.
  List<String> get _official {
    final s = _saved[CensusKeys.category] ?? const <String>[];
    return s.isNotEmpty ? mergeOptions(s, const []) : kCategoriasOficiales;
  }

  /// Secundarias elegidas, sin la que ya sea la principal.
  List<String> get _extraClean {
    final main = _sel[CensusKeys.category]!.trim().toLowerCase();
    return [
      for (final v in _extra)
        if (v.toLowerCase() != main) v,
    ];
  }

  List<String> get _extraOptions {
    final main = _sel[CensusKeys.category]!.trim().toLowerCase();
    final official = _official;
    final all = official.isNotEmpty
        ? official
        : mergeOptions([
            ...optionsFor(_people, CensusKeys.category),
            for (final p in _people) ...p.secondary,
          ], const []);
    return [
      for (final v in all)
        if (v.toLowerCase() != main) v,
    ];
  }

  String _original(String key) => key == CensusKeys.categoryExtra
      ? joinCategories(widget.person.secondary)
      : widget.person.get(key);

  void _setStatus(String v) {
    setState(() {
      _sel[CensusKeys.status] = v;
      if (v == 'BAJA') {
        if (_bajaDate.isEmpty) _bajaDate = _date(DateTime.now());
      } else {
        _sel[CensusKeys.bajaReason] = '';
        _bajaDate = '';
      }
    });
  }

  static const _tipos = {
    'Fin de contrato': 'FIN_CONTRATO',
    'Otra área de Sevilla': 'FUERA_AGS',
    'Jubilado': 'JUBILADO',
    'Desafiliado': 'DESAFILIADO',
    'Afiliado otra provincia': 'OTRA_PROVINCIA',
    'Alta en AGS Sur': 'ALTA_AGS',
  };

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

  bool get _yaBaja => widget.person.get(CensusKeys.status) == 'BAJA';

  bool get _esJubilado =>
      widget.person.get(CensusKeys.bajaReason).trim().toUpperCase() ==
          'JUBILADO' ||
      widget.person.get(CensusKeys.center).trim().toUpperCase() == 'JUBILADOS';

  String get _estadoLabel {
    if (_esJubilado) return 'Jubilado';
    if (_tipoBaja.isNotEmpty) {
      return _tipos.entries.firstWhere((e) => e.value == _tipoBaja).key;
    }
    return _sel[CensusKeys.status] == 'BAJA' ? 'Baja del AGS' : 'Activo';
  }

  List<String> get _estadoOpts => _esJubilado
      ? ['Jubilado']
      : _yaBaja
      ? ['Activo', 'Baja del AGS']
      : _isSmall
      ? ['Activo', ..._tipos.keys.where((k) => k != 'Alta en AGS Sur')]
      : ['Activo', ..._tipos.keys.where((k) => k != 'Otra área de Sevilla')];

  void _pickEstado(String v) {
    if (_esJubilado || v.isEmpty) return;
    _tipoBaja = _tipos[v] ?? '';
    _bajaCentro = '';
    _setStatus((v == 'Activo') ? 'ACTIVO' : 'BAJA');
  }

  Future<void> _bajaDirecta(Map<String, String> changes) async {
    if (_tipoBaja == 'ALTA_AGS' && _bajaCentro.trim().isEmpty) {
      setState(() => _error = 'Elige el centro en el AGS Sur.');
      return;
    }
    const propias = {
      CensusKeys.status,
      CensusKeys.bajaReason,
      CensusKeys.bajaDate,
    };
    if (changes.keys.any((k) => !propias.contains(k))) {
      setState(
        () => _error =
            'Guarda primero los demás cambios y después cambia el estado.',
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final notifier = ref.read(censusProviderFor(widget.source).notifier);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await SaveQueue.instance.idle;
      final avisos = await notifier.bajaPersona(
        widget.person,
        _tipoBaja,
        _tipoBaja == 'OTRA_PROVINCIA'
            ? (_provincias[_bajaCentro] ?? '')
            : _bajaCentro.trim(),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            avisos.isEmpty
                ? 'Estado cambiado'
                : 'Estado cambiado. ${avisos.join(' ')}',
          ),
        ),
      );
      ref
          .read(
            censusProviderFor(
              censusSources.firstWhere(
                (s) => s.sheetId != widget.source.sheetId,
              ),
            ).notifier,
          )
          .loadFromGoogle();
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo cambiar el estado: $e';
      });
    }
  }

  Map<String, String> _values() => {
    CensusKeys.name: _name.text.trim(),
    CensusKeys.dni: _dni.text.trim().toUpperCase(),
    if (_hasDniValid) CensusKeys.dniValid: _dniValid.text.trim(),
    CensusKeys.phone: _phone.text.replaceAll(RegExp(r'\s'), ''),
    CensusKeys.email: _email.text.trim(),
    if (widget.person.hasExtraColumn)
      CensusKeys.categoryExtra: joinCategories(_extraClean),
    ..._sel,
    CensusKeys.bajaDate: _bajaDate,
  };

  String? _validate(Map<String, String> v) {
    if (v[CensusKeys.name]!.isEmpty) return 'Falta el nombre y apellidos';
    final ph = v[CensusKeys.phone]!;
    if (ph.isEmpty) return 'Falta el teléfono';
    if (!RegExp(r'^\d{9}$').hasMatch(ph)) {
      return 'El teléfono debe tener 9 dígitos';
    }
    final dupPhone = _people.where(
      (x) => x.row != widget.person.row && _last9(x.phone) == ph,
    );
    if (dupPhone.isNotEmpty) {
      return 'Ese teléfono ya lo tiene: ${dupPhone.first.name}';
    }
    final dni = v[CensusKeys.dni]!;
    if (dni.isNotEmpty) {
      final dup = _people.any(
        (x) => x.row != widget.person.row && x.dni.toUpperCase() == dni,
      );
      if (dup) return 'Ya existe otra persona con ese DNI';
    }
    final dv = v[CensusKeys.dniValid] ?? '';
    if (dv.isNotEmpty && !isValidEsDate(dv)) {
      return 'La validez del DNI no es una fecha válida (dd/mm/aaaa)';
    }
    final em = v[CensusKeys.email]!;
    if (em.isNotEmpty && !em.contains('@')) return 'Correo no válido';
    return null;
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar definitivamente'),
        content: Text(
          '¿Eliminar definitivamente a ${widget.person.name}?\n\n'
          'Se borra de TODO: AGS Sur, censo general, desafiliados, contactos y agenda. '
          'No se puede deshacer.',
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
    final notifier = ref.read(censusProviderFor(widget.source).notifier);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await SaveQueue.instance.idle;
      final avisos = await notifier.deletePerson(widget.person);
      if (!_isSmall) {
        ref
            .read(censusProviderFor(censusSources.first).notifier)
            .loadFromGoogle();
      }
      if (ref.read(censusProviderFor(censusSources.last)).people.isNotEmpty) {
        ref
            .read(censusProviderFor(censusSources.last).notifier)
            .loadFromGoogle();
      }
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
        _saving = false;
        _error = 'No se pudo eliminar: $e';
      });
    }
  }

  Future<void> _save() async {
    final v = _values();
    final err = _validate(v);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final changes = {
      for (final e in v.entries)
        if (e.value != _original(e.key)) e.key: e.value,
    };
    if (changes.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    if (_sel[CensusKeys.status] == 'BAJA' &&
        widget.person.get(CensusKeys.status) != 'BAJA') {
      await _bajaDirecta(changes);
      return;
    }
    changes[CensusKeys.modified] = _stamp(DateTime.now());
    ref
        .read(censusProviderFor(widget.source).notifier)
        .guardarEnCola(widget.person, changes);
    Navigator.of(context).pop();
  }

  Future<void> _remember(String key, String v, List<String> current) async {
    if (!_listKeys.contains(key) || v.isEmpty) return;
    final known = current.any((o) => o.toLowerCase() == v.toLowerCase());
    if (known) return;
    setState(
      () => _saved = {
        ..._saved,
        key: [...(_saved[key] ?? []), v],
      },
    );
    try {
      await addValueProxy(widget.source.sheetId, key, v);
    } catch (_) {}
  }

  Widget _text(
    String label,
    TextEditingController c,
    IconData icon, {
    TextInputType? type,
  }) {
    return TextField(
      controller: c,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _dateField(String label, TextEditingController c) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [DateSlashFormatter()],
      decoration: InputDecoration(
        labelText: label,
        hintText: '__/__/____',
        prefixIcon: const Icon(Icons.event),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _opt(
    String label,
    String key, {
    bool allowNew = true,
    List<String>? fixed,
  }) {
    final isCategory = key == CensusKeys.category;
    final official = isCategory ? _official : const <String>[];
    final onlyOfficial = isCategory && official.isNotEmpty;
    final options = onlyOfficial
        ? official
        : mergeOptions(fixed ?? optionsFor(_people, key), [
            ...(_saved[key] ?? const <String>[]),
            if (key == CensusKeys.center && !_isSmall) ...trasladosHospitales,
          ]);
    return CensusOptionField(
      label: label,
      value: _sel[key]!,
      options: options,
      allowNew: onlyOfficial ? false : allowNew,
      onChanged: (v) {
        setState(() => _sel[key] = v);
        _remember(key, v, options);
      },
    );
  }

  /// Centros del AGS Sur para dar de alta desde el Provincial.
  List<String> get _agsCentros {
    final ags = ref.watch(censusProviderFor(censusSources.first)).people;
    const skip = {'DESEMPLEADOS', 'FUERA DEL AGS', 'JUBILADOS'};
    return [
      for (final v in mergeOptions([
        ...optionsFor(ags, CensusKeys.center),
        ...(_agsSaved[CensusKeys.center] ?? const <String>[]),
        ...trasladosCentrosAgsSur.values,
      ], const <String>[]))
        if (!skip.contains(v.trim().toUpperCase())) v,
    ];
  }

  Widget _extraField() {
    final options = _extraOptions;
    return CensusMultiField(
      label: 'Categorías secundarias',
      values: _extraClean,
      options: options,
      onChanged: (list) {
        setState(() => _extra = list);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final canSave = ref.watch(
      censusProviderFor(widget.source).select((s) => s.fromGoogle),
    );
    final p = widget.person;
    final isBaja = _sel[CensusKeys.status] == 'BAJA';

    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!canSave)
                const CensusSection(
                  title: 'Solo lectura',
                  children: [
                    Text('Censo cargado desde archivo: no se puede guardar.'),
                  ],
                ),
              CensusSection(
                title: 'Datos personales',
                children: [
                  _text('Nombre y apellidos *', _name, Icons.person),
                  _text(
                    'Teléfono *',
                    _phone,
                    Icons.phone,
                    type: TextInputType.phone,
                  ),
                  _text('DNI (opcional)', _dni, Icons.badge),
                  if (_hasDniValid)
                    _dateField('Validez del DNI (opcional)', _dniValid),
                  _text(
                    'Correo (opcional)',
                    _email,
                    Icons.email,
                    type: TextInputType.emailAddress,
                  ),
                ],
              ),
              CensusSection(
                title: 'Puesto',
                children: [
                  _opt('Categoría (principal)', CensusKeys.category),
                  if (p.hasExtraColumn)
                    _extraField()
                  else if (_isSmall)
                    const Text(
                      'Falta la columna CATEGORIAS SECUNDARIAS en la hoja.',
                    ),
                  _opt('Vinculación', CensusKeys.link),
                  _opt('Centro de trabajo', CensusKeys.center),
                  _opt('Servicio', CensusKeys.service),
                ],
              ),
              CensusSection(
                title: 'Situación',
                children: [
                  CensusOptionField(
                    label: 'Estado',
                    value: _estadoLabel,
                    options: _estadoOpts,
                    allowNew: false,
                    onChanged: _pickEstado,
                  ),
                  if (isBaja && widget.person.get(CensusKeys.status) == 'BAJA')
                    _opt('Motivo de baja', CensusKeys.bajaReason),
                  if (isBaja && _yaBaja) Text('Fecha de baja: $_bajaDate'),
                  if (_tipoBaja == 'FUERA_AGS')
                    CensusOptionField(
                      label: 'Centro de destino en el área de Sevilla (opcional)',
                      value: _bajaCentro,
                      options: trasladosHospitales,
                      allowNew: true,
                      onChanged: (v) => setState(() => _bajaCentro = v),
                    ),
                  if (_tipoBaja == 'OTRA_PROVINCIA')
                    CensusOptionField(
                      label: 'Provincia (opcional)',
                      value: _bajaCentro,
                      options: _provincias.keys.toList(),
                      allowNew: false,
                      onChanged: (v) => setState(() => _bajaCentro = v),
                    ),
                  if (_tipoBaja == 'ALTA_AGS')
                    CensusOptionField(
                      label: 'Centro en AGS Sur *',
                      value: _bajaCentro,
                      options: _agsCentros,
                      allowNew: false,
                      onChanged: (v) => setState(() => _bajaCentro = v),
                    ),
                  Text(
                    'Alta: ${p.get(CensusKeys.altaDate)}\n'
                    'Última modificación: ${p.get(CensusKeys.modified)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              if (canSave)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Eliminar definitivamente'),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: cs.error)),
                ),
              FilledButton.icon(
                onPressed: (_saving || !canSave) ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Guardar cambios'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
