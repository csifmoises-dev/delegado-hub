// lib/features/census/census_multi_field.dart
import 'package:material_ui/material_ui.dart';

import 'census_search.dart';

/// Campo de selección múltiple con buscador y, si se permite, "Añadir valor nuevo".
class CensusMultiField extends StatelessWidget {
  const CensusMultiField({
    super.key,
    required this.label,
    required this.values,
    required this.options,
    required this.onChanged,
    this.allowNew = true,
  });

  final String label;
  final List<String> values;
  final List<String> options;
  final ValueChanged<List<String>> onChanged;
  final bool allowNew;

  Future<void> _open(BuildContext context) async {
    final items = <String>{...options, ...values}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final result = await showDialog<List<String>>(
      context: context,
      builder: (_) => _MultiDialog(
        label: label,
        options: items,
        selected: values,
        allowNew: allowNew,
      ),
    );
    if (result != null) onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _open(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: const Icon(Icons.edit),
        ),
        child: values.isEmpty
            ? const Text('(ninguna)')
            : Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final v in values)
                    Chip(label: Text(v), visualDensity: VisualDensity.compact),
                ],
              ),
      ),
    );
  }
}

class _MultiDialog extends StatefulWidget {
  const _MultiDialog({
    required this.label,
    required this.options,
    required this.selected,
    required this.allowNew,
  });

  final String label;
  final List<String> options;
  final List<String> selected;
  final bool allowNew;

  @override
  State<_MultiDialog> createState() => _MultiDialogState();
}

class _MultiDialogState extends State<_MultiDialog> {
  late final List<String> _options = [...widget.options];
  late final Set<String> _sel = {...widget.selected};
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<String> get _visible {
    final tokens = foldText(_query)
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return _options;
    return _options.where((o) {
      final hay = foldText(o);
      return tokens.every(hay.contains);
    }).toList();
  }

  String get _newValue => _query.trim().toUpperCase();

  bool get _canAdd {
    final q = _newValue;
    if (!widget.allowNew || q.isEmpty) return false;
    return !_options.any((o) => o.toLowerCase() == q.toLowerCase());
  }

  void _add() {
    final v = _newValue;
    setState(() {
      _options.add(v);
      _options.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      _sel.add(v);
      _ctrl.clear();
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final desktop = MediaQuery.of(context).size.width > 600;
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.label),
      content: SizedBox(
        width: 380,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _ctrl,
              autofocus: desktop,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: widget.allowNew
                    ? 'Buscar o escribir una nueva...'
                    : 'Buscar...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _ctrl.clear();
                          setState(() => _query = '');
                        },
                      ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  if (_canAdd)
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.add_circle, color: cs.primary),
                      title: Text(
                        'Añadir "$_newValue" como valor nuevo',
                        style: TextStyle(
                          color: cs.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: _add,
                    ),
                  for (final o in visible)
                    CheckboxListTile(
                      dense: true,
                      value: _sel.contains(o),
                      title: Text(o),
                      onChanged: (on) => setState(() {
                        if (on == true) {
                          _sel.add(o);
                        } else {
                          _sel.remove(o);
                        }
                      }),
                    ),
                  if (visible.isEmpty && !_canAdd)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: Text('Sin resultados')),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, [
            for (final o in _options)
              if (_sel.contains(o)) o,
          ]),
          child: Text('Aplicar (${_sel.length})'),
        ),
      ],
    );
  }
}