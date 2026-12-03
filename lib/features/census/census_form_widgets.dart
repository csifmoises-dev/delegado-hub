import 'package:flutter/material.dart';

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
        side: BorderSide(color: cs.primary.withOpacity(0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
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

  static const _newKey = '__new__';

  Future<String?> _ask(BuildContext context) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Nuevo valor: $label'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Añadir'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = <String>{...options};
    if (value.isNotEmpty) items.add(value);
    return DropdownButtonFormField<String>(
      key: ValueKey('$label|$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: [
        const DropdownMenuItem(value: '', child: Text('(sin indicar)')),
        for (final o in items)
          DropdownMenuItem(
            value: o,
            child: Text(o, overflow: TextOverflow.ellipsis),
          ),
        if (allowNew)
          const DropdownMenuItem(
            value: _newKey,
            child: Text('+ Añadir nuevo valor…'),
          ),
      ],
      onChanged: (v) async {
        if (v == null) return;
        if (v != _newKey) {
          onChanged(v);
          return;
        }
        final n = await _ask(context);
        if (n != null && n.isNotEmpty) onChanged(n);
      },
    );
  }
}
