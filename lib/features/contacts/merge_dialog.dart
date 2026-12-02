import 'package:flutter/material.dart';

Future<String?> showMergeDialog(
  BuildContext context,
  List<String> values, {
  String? suggested,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _MergeDialog(
      values: values,
      suggested: suggested ?? values.first,
    ),
  );
}

class _MergeDialog extends StatefulWidget {
  const _MergeDialog({required this.values, required this.suggested});

  final List<String> values;
  final String suggested;

  @override
  State<_MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends State<_MergeDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.suggested);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Unificar nombres'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Todos estos nombres pasarán a ser uno solo:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in widget.values)
                  ActionChip(
                    label: Text(v),
                    onPressed: () => setState(() => _ctrl.text = v),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _ctrl,
              decoration: const InputDecoration(labelText: 'Nombre final'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            final t = _ctrl.text.trim();
            if (t.isNotEmpty) Navigator.of(context).pop(t);
          },
          child: const Text('Unificar'),
        ),
      ],
    );
  }
}
