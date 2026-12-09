// lib/features/census/census_form_widgets.dart
import 'package:material_ui/material_ui.dart';

import 'census_search.dart';

class CensusSection extends StatelessWidget {
  const CensusSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.primary.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth > 560
                    ? (box.maxWidth - 12) / 2
                    : box.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final c in children) SizedBox(width: w, child: c),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class CensusOptionField extends StatelessWidget {
  const CensusOptionField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.allowNew = true,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final bool allowNew;

  Future<void> _open(BuildContext context) async {
    final items = <String>{...options};
    // El valor actual solo se añade si el campo admite valores libres.
    // En listas cerradas (categoría oficial) no se cuela el valor antiguo.
    if (value.isNotEmpty && allowNew) items.add(value);
    final list = items.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _SearchDialog(
        label: label,
        options: list,
        selected: value,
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
          suffixIcon: const Icon(Icons.search),
        ),
        child: Text(
          value.isEmpty ? '(sin indicar)' : value,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _SearchDialog extends StatefulWidget {
  const _SearchDialog({
    required this.label,
    required this.options,
    required this.selected,
    required this.allowNew,
  });

  final String label;
  final List<String> options;
  final String selected;
  final bool allowNew;

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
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
    if (tokens.isEmpty) return widget.options;
    return widget.options.where((o) {
      final hay = foldText(o);
      return tokens.every(hay.contains);
    }).toList();
  }

  bool get _canAdd {
    final q = _query.trim();
    if (!widget.allowNew || q.isEmpty) return false;
    return !widget.options.any((o) => o.toLowerCase() == q.toLowerCase());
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
        height: 360,
        child: Column(
          children: [
            TextField(
              controller: _ctrl,
              autofocus: desktop,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: widget.allowNew
                    ? 'Buscar o escribir uno nuevo...'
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
                        'Añadir "${_query.trim()}" como valor nuevo',
                        style: TextStyle(
                          color: cs.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => Navigator.pop(context, _query.trim()),
                    ),
                  if (_query.isEmpty)
                    ListTile(
                      dense: true,
                      title: const Text('(sin indicar)'),
                      selected: widget.selected.isEmpty,
                      onTap: () => Navigator.pop(context, ''),
                    ),
                  for (final o in visible)
                    ListTile(
                      dense: true,
                      title: Text(o),
                      selected: o == widget.selected,
                      trailing: o == widget.selected
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(context, o),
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
      ],
    );
  }
}
