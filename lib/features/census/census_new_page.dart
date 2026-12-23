// lib/features/census/census_new_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_form_widgets.dart';
import 'census_multi_field.dart';
import 'census_official.dart';
import 'census_options.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_search.dart';
import 'census_source.dart';

String _last9(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  return d.length >= 9 ? d.substring(d.length - 9) : '';
}

class CensusNewPage extends ConsumerStatefulWidget {
  const CensusNewPage({
    super.key,
    required this.source,
    this.name,
    this.category,
    this.link,
    this.center,
    this.dniOff,
    this.dniD4,
  });

  final CensusSource source;
  final String? name;
  final String? category;
  final String? link;
  final String? center;
  final int? dniOff;
  final String? dniD4;

  @override
  ConsumerState<CensusNewPage> createState() => _CensusNewPageState();
}

class _CensusNewPageState extends ConsumerState<CensusNewPage> {
  static const _selKeys = [
    CensusKeys.category,
    CensusKeys.link,
    CensusKeys.center,
    CensusKeys.service,
  ];

  final _name = TextEditingController();
  final _dni = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final Map<String, String> _sel = {for (final k in _selKeys) k: ''};
  List<String> _extra = [];
  bool _saving = false;
  String? _error;

  String _match(Iterable<String> options, String? value) {
    final v = foldText(value ?? '').trim();
    for (final o in options) {
      if (v.isNotEmpty && foldText(o).trim() == v) return o;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _name.text = widget.name ?? '';
    _sel[CensusKeys.category] = _match(kCategoriasOficiales, widget.category);
    _sel[CensusKeys.link] = _match(
      optionsFor(_people, CensusKeys.link),
      widget.link,
    );
    _sel[CensusKeys.center] = _match(
      optionsFor(_people, CensusKeys.center),
      widget.center,
    );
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

  List<String> get _extraClean {
    final main = _sel[CensusKeys.category]!.trim().toLowerCase();
    return [
      for (final v in _extra)
        if (v.toLowerCase() != main) v,
    ];
  }

  Map<String, String> _values() => {
    CensusKeys.name: _name.text.trim(),
    CensusKeys.dni: _dni.text.trim().toUpperCase(),
    CensusKeys.phone: _phone.text.replaceAll(RegExp(r'\s'), ''),
    CensusKeys.email: _email.text.trim(),
    for (final e in _sel.entries)
      if (e.value.isNotEmpty) e.key: e.value,
    if (_extraClean.isNotEmpty)
      CensusKeys.categoryExtra: joinCategories(_extraClean),
    CensusKeys.status: 'ACTIVO',
  };

  String? _validate(Map<String, String> v) {
    if (v[CensusKeys.name]!.isEmpty) return 'Falta el nombre y apellidos';
    final ph = v[CensusKeys.phone]!;
    if (ph.isEmpty) return 'Falta el teléfono';
    if (!RegExp(r'^\d{9}$').hasMatch(ph)) {
      return 'El teléfono debe tener 9 dígitos';
    }
    final dup = _people.where((x) => _last9(x.phone) == ph);
    if (dup.isNotEmpty) {
      return 'Ya existe una persona con ese teléfono: ${dup.first.name}';
    }
    final dni = v[CensusKeys.dni]!;
    if (dni.isNotEmpty &&
        _people.any((x) => x.dni.toUpperCase() == dni)) {
      return 'Ya existe una persona con ese DNI';
    }
    final d4 = widget.dniD4;
    final off = widget.dniOff;
    if (d4 != null && off != null) {
      if (dni.length != 9) return 'Falta el DNI completo';
      if (dni.substring(off, off + 4) != d4) {
        return 'El DNI no coincide con el de la plantilla';
      }
    }
    final em = v[CensusKeys.email]!;
    if (em.isNotEmpty && !em.contains('@')) return 'Correo no válido';
    return null;
  }

  Future<void> _showAvisos(List<String> avisos) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Afiliado creado. Avisos'),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: [for (final a in avisos) Text('• $a\n')],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final v = _values();
    final err = _validate(v);
    if (err != null) {
      setState(() => _error = err);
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
      final avisos = await addPersonProxy(widget.source.sheetId, v);
      await notifier.loadFromGoogle();
      if (!mounted) return;
      if (avisos.isNotEmpty) {
        await _showAvisos(avisos);
      } else {
        messenger.showSnackBar(
          const SnackBar(content: Text('Afiliado creado')),
        );
      }
      nav.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo crear: $e';
      });
    }
  }

  Widget _text(
    String label,
    TextEditingController c,
    IconData icon, {
    TextInputType? type,
    String? hint,
  }) {
    return TextField(
      controller: c,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _opt(String label, String key) {
    final isCat = key == CensusKeys.category;
    return CensusOptionField(
      label: label,
      value: _sel[key]!,
      options: isCat ? kCategoriasOficiales : optionsFor(_people, key),
      allowNew: false,
      onChanged: (v) => setState(() => _sel[key] = v),
    );
  }

  Widget _extraField() {
    final main = _sel[CensusKeys.category]!.trim().toLowerCase();
    return CensusMultiField(
      label: 'Categorías secundarias',
      values: _extraClean,
      options: [
        for (final v in kCategoriasOficiales)
          if (v.toLowerCase() != main) v,
      ],
      onChanged: (list) => setState(() => _extra = list),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo afiliado')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CensusSection(
                title: 'Datos personales',
                children: [
                  _text(
                    'Nombre y apellidos *',
                    _name,
                    Icons.person,
                    hint: 'APELLIDOS, NOMBRE',
                  ),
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
                  _extraField(),
                  _opt('Vinculación', CensusKeys.link),
                  _opt('Centro de trabajo', CensusKeys.center),
                  _opt('Servicio', CensusKeys.service),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: cs.error)),
                ),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add),
                label: const Text('Crear afiliado'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}