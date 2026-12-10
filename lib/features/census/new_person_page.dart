import 'census_official.dart';
// lib/features/census/new_person_page.dart
import 'package:material_ui/material_ui.dart';

import 'census_proxy.dart';

const _dropdowns = [
  ('CATEGORIA', 'Categoría'),
  ('VINCULACION', 'Vinculación'),
  ('CENTRO TRABAJO', 'Centro de trabajo'),
];

class NewPersonPage extends StatefulWidget {
  const NewPersonPage({super.key, required this.sheetId});
  final String sheetId;

  @override
  State<NewPersonPage> createState() => _NewPersonPageState();
}

class _NewPersonPageState extends State<NewPersonPage> {
  final _dni = TextEditingController();
  final _name = TextEditingController();
  final _service = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _chosen = <String, String?>{};
  Map<String, List<String>> _lists = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_dni, _name, _service, _phone, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  String _msg(Object e) => e is StateError ? e.message : '$e';

  Future<void> _load() async {
    try {
      final l = await fetchListsProxy(widget.sheetId);
      if (!mounted) return;
      setState(() {
        _lists = {...l, if ((l['CATEGORIA'] ?? const <String>[]).isEmpty) 'CATEGORIA': kCategoriasOficiales};
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _msg(e);
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_dni.text.trim().isEmpty || _name.text.trim().isEmpty) {
      setState(() => _error = 'El DNI y el nombre completo son obligatorios.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final avisos = await addPersonProxy(widget.sheetId, {
        'DNI': _dni.text.trim(),
        'NOMBRE COMPLETO': _name.text.trim(),
        'SERVICIO': _service.text.trim(),
        'TELEFONO': _phone.text.trim(),
        'EMAIL': _email.text.trim(),
        for (final e in _chosen.entries)
          if (e.value != null) e.key: e.value!,
      });
      if (!mounted) return;
      if (avisos.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Guardado, con avisos'),
            content: Text(avisos.join('\n\n')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(c).pop(),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _msg(e);
      });
    }
  }

  Widget _text(TextEditingController c, String label, {String? hint}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      );

  Widget _drop(String key, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      initialValue: _chosen[key],
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in _lists[key] ?? const <String>[])
          DropdownMenuItem(value: v, child: Text(v)),
      ],
      onChanged: (v) => _chosen[key] = v,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo contacto · AGS Sur')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                    children: [
                      _text(_dni, 'DNI *'),
                      _text(
                        _name,
                        'Nombre completo *',
                        hint: 'APELLIDOS, NOMBRE',
                      ),
                      for (final d in _dropdowns) _drop(d.$1, d.$2),
                      _text(_service, 'Servicio'),
                      _text(_phone, 'Teléfono'),
                      _text(_email, 'Email'),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'Guardando…' : 'Guardar'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
