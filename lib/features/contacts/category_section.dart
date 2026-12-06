import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'merge_dialog.dart';

class CategorySection extends StatefulWidget {
  const CategorySection({
    super.key,
    required this.title,
    required this.counts,
    required this.onMerge,
  });

  final String title;
  final Map<String, int> counts;
  final void Function(List<String> values, String finalName) onMerge;

  @override
  State<CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<CategorySection> {
  final Set<String> _selected = {};

  Future<void> _merge() async {
    final values = _selected.toList();
    final name = await showMergeDialog(context, values);
    if (name == null) return;
    widget.onMerge(values, name);
    setState(() => _selected.clear());
  }

  Future<void> _copy() async {
    final text = widget.counts.entries
        .map((e) => '${e.key} (${e.value})')
        .join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Lista copiada')));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text('${widget.title} (${widget.counts.length})'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copiar lista'),
                ),
                ElevatedButton(
                  onPressed: _selected.length >= 2 ? _merge : null,
                  child: Text('Unificar seleccionados (${_selected.length})'),
                ),
              ],
            ),
          ),
          for (final e in widget.counts.entries)
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: _selected.contains(e.key),
              onChanged: (v) => setState(() {
                if (v == true) {
                  _selected.add(e.key);
                } else {
                  _selected.remove(e.key);
                }
              }),
              title: Text(e.key),
              secondary: Text('${e.value}'),
            ),
        ],
      ),
    );
  }
}
