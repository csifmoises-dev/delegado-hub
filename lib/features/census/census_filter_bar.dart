// lib/features/census/census_filter_bar.dart
import 'package:material_ui/material_ui.dart';

import 'census_filters.dart';
import 'census_options.dart';
import 'census_person.dart';
import 'census_search.dart';

class CensusFilterBar extends StatelessWidget {
  const CensusFilterBar({
    super.key,
    required this.people,
    required this.filters,
    required this.onChanged,
  });

  final List<CensusPerson> people;
  final CensusFilters filters;
  final ValueChanged<CensusFilters> onChanged;

  Future<void> _pick(BuildContext context, String key, String label) async {
    final options = key == CensusKeys.status
        ? ['ACTIVO', 'BAJA']
        : [
            if (people.any((p) => p.get(key).trim().isEmpty)) '',
            ...optionsFor(people, key),
          ];
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (_) => _PickDialog(
        label: label,
        options: options,
        selected: filters[key] ?? {},
      ),
    );
    if (result == null) return;
    onChanged({...filters, key: result});
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final f in filterFields) _button(context, f.$1, f.$2),
        if (hasActiveFilters(filters))
          TextButton.icon(
            onPressed: () => onChanged({}),
            icon: const Icon(Icons.filter_alt_off),
            label: const Text('Borrar filtros'),
          ),
      ],
    );
  }

  Widget _button(BuildContext context, String key, String label) {
    final n = (filters[key] ?? {}).length;
    final text = n > 0 ? '$label ($n)' : label;
    final icon = Icon(n > 0 ? Icons.filter_alt : Icons.filter_alt_outlined);
    return n > 0
        ? FilledButton.tonalIcon(
            onPressed: () => _pick(context, key, label),
            icon: icon,
            label: Text(text),
          )
        : OutlinedButton.icon(
            onPressed: () => _pick(context, key, label),
            icon: icon,
            label: Text(text),
          );
  }
}

class _PickDialog extends StatefulWidget {
  const _PickDialog({
    required this.label,
    required this.options,
    required this.selected,
  });

  final String label;
  final List<String> options;
  final Set<String> selected;

  @override
  State<_PickDialog> createState() => _PickDialogState();
}

class _PickDialogState extends State<_PickDialog> {
  late final Set<String> _sel = {...widget.selected};
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _text(String o) => o.isEmpty ? '(sin indicar)' : o;

  List<String> get _visible {
    final tokens = foldText(_query)
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return widget.options;
    return widget.options.where((o) {
      final hay = foldText(_text(o));
      return tokens.every(hay.contains);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final desktop = MediaQuery.of(context).size.width > 600;
    return AlertDialog(
      title: Text(widget.label),
      content: SizedBox(
        width: 380,
        height: 460,
        child: Column(
          children: [
            TextField(
              controller: _search,
              autofocus: desktop,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Buscar ${widget.label.toLowerCase()}...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.start,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: visible.isEmpty
                        ? null
                        : () => setState(() => _sel.addAll(visible)),
                    icon: const Icon(Icons.done_all),
                    label: Text('Marcar todos (${visible.length})'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _sel.removeAll(visible)),
                    child: const Text('Quitar todos'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const Center(child: Text('Sin resultados'))
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (_, i) {
                        final o = visible[i];
                        return CheckboxListTile(
                          dense: true,
                          value: _sel.contains(o),
                          title: Text(_text(o)),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              _sel.add(o);
                            } else {
                              _sel.remove(o);
                            }
                          }),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, <String>{}),
          child: const Text('Limpiar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _sel),
          child: Text('Aplicar (${_sel.length})'),
        ),
      ],
    );
  }
}