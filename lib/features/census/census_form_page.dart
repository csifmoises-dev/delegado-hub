import 'census_official.dart';
// lib/features/census/census_form_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_form_widgets.dart';
import 'census_lists.dart';
import 'census_multi_field.dart';
import 'census_options.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_source.dart';

String _two(int n) => n.toString().padLeft(2, '0');
String _date(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';
String _stamp(DateTime d) => '${_date(d)} ${_two(d.hour)}:${_two(d.minute)}';

String _last9(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  return d.length >= 9 ? d.substring(d.length - 9) : '';
}

class CensusFormPage extends ConsumerStatefulWidget {
  const CensusFormPage({super.key, required this.person, required this.source});

  final CensusPerson person;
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

  late final _name = TextEditingController(text: widget.person.name);
  late final _dni = TextEditingController(text: widget.person.dni);
  late final _phone = TextEditingController(text: widget.person.phone);
  late final _email = TextEditingController(text: widget.person.email);
  late final Map<String, String> _sel = {
    for (final k in _selKeys)
      k: (k == CensusKeys.status && widget.person.get(k).isEmpty) ? 'ACTIVO' : widget.person.get(k),
  };
  late List<String> _extra = [...widget.person.secondary];
  late String _bajaDate = widget.person.get(CensusKeys.bajaDate);
  Map<String, List<String>> _saved = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    loadSavedLists(widget.source.sheetId).then((m) {
      if (mounted) setState(() => _saved = m);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _dni.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  List<CensusPerson> get _people =>
      ref.read(censusProviderFor(widget.source)).people;

  bool get _isSmall => widget.source.sheetId == censusSources.first.sheetId;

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

  Map<String, String> _values() => {
    CensusKeys.name: _name.text.trim(),
    CensusKeys.dni: _dni.text.trim().toUpperCase(),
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
      final avisos = await notifier.deletePerson(widget.person);
      if (ref.read(censusProviderFor(censusSources.last)).people.isNotEmpty) {
        ref.read(censusProviderFor(censusSources.last).notifier).loadFromGoogle();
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

  Future<void> _baja(Map<String, String> changes) async {
    const propias = {
      CensusKeys.status,
      CensusKeys.bajaReason,
      CensusKeys.bajaDate,
    };
    if (changes.keys.any((k) => !propias.contains(k))) {
      setState(
        () => _error = 'Guarda primero los demás cambios y después da de baja.',
      );
      return;
    }
    var tipo = 'FIN_CONTRATO';
    var centroTxt = '';
    final res = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          Widget opt(String t, String titulo, String sub) => ListTile(
            contentPadding: EdgeInsets.zero,
            selected: tipo == t,
            leading: Icon(
              tipo == t
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(titulo),
            subtitle: Text(sub),
            onTap: () => setD(() => tipo = t),
          );
          return AlertDialog(
            title: const Text('Dar de baja'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  opt(
                    'FIN_CONTRATO',
                    'Fin de contrato',
                    'Pasa a DESEMPLEADOS. Sigue activo en el censo y en contactos.',
                  ),
                  opt(
                    'FUERA_AGS',
                    'Fuera del AGS',
                    'Sale del censo AGS Sur (pestaña FUERA DEL AGS). Sigue en contactos con nota.',
                  ),
                  opt(
                    'DESAFILIADO',
                    'Desafiliado',
                    'Sale del censo (pestaña DESAFILIADOS). En contactos queda con la nota DESAFILIADO.',
                  ),
                  if (tipo == 'FUERA_AGS')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextField(
                        onChanged: (t) => centroTxt = t,
                        decoration: const InputDecoration(
                          labelText: 'Centro o motivo (opcional)',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, [tipo, centroTxt.trim()]),
                child: const Text('Dar de baja'),
              ),
            ],
          );
        },
      ),
    );
    if (res == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final notifier = ref.read(censusProviderFor(widget.source).notifier);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final avisos = await notifier.bajaPersona(widget.person, res[0], res[1]);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            avisos.isEmpty ? 'Baja realizada' : 'Baja realizada. ${avisos.join(' ')}',
          ),
        ),
      );
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo dar de baja: $e';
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
      await _baja(changes);
      return;
    }
    changes[CensusKeys.modified] = _stamp(DateTime.now());
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(censusProviderFor(widget.source).notifier)
          .savePerson(widget.person, changes);
      messenger.showSnackBar(
        const SnackBar(content: Text('Guardado en Drive')),
      );
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar: $e';
      });
    }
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
        : mergeOptions(
            fixed ?? optionsFor(_people, key),
            _saved[key] ?? const [],
          );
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
                    value: _sel[CensusKeys.status] == 'BAJA' ? 'Baja del AGS' : _sel[CensusKeys.status]!,
                    options: const ['ACTIVO', 'Baja del AGS'],
                    allowNew: false,
                    onChanged: (v) => _setStatus(v == 'Baja del AGS' ? 'BAJA' : v),
                  ),
                  if (isBaja && widget.person.get(CensusKeys.status) == 'BAJA') _opt('Motivo de baja', CensusKeys.bajaReason),
                  if (isBaja) Text(widget.person.get(CensusKeys.status) == 'BAJA' ? 'Fecha de baja: $_bajaDate' : 'Al guardar elegirás el tipo de baja.'),
                  Text(
                    'Alta: ${p.get(CensusKeys.altaDate)}\n'
                    'Última modificación: ${p.get(CensusKeys.modified)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              if (_isSmall && canSave)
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
