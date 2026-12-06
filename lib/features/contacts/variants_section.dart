import 'package:material_ui/material_ui.dart';

import 'merge_dialog.dart';
import 'variant_groups.dart';

class VariantsSection extends StatelessWidget {
  const VariantsSection({
    super.key,
    required this.title,
    required this.counts,
    required this.onMerge,
  });

  final String title;
  final Map<String, int> counts;
  final void Function(List<String> values, String finalName) onMerge;

  @override
  Widget build(BuildContext context) {
    final groups = findVariantGroups(counts);
    if (groups.isEmpty) {
      return Card(
        child: ListTile(
          dense: true,
          title: Text('$title: sin duplicados evidentes'),
        ),
      );
    }
    return Card(
      color: const Color(0xFFFFF3F9),
      child: ExpansionTile(
        title: Text('$title: ${groups.length} posibles duplicados'),
        children: [
          for (final g in groups)
            ListTile(
              dense: true,
              title: SelectableText('Propuesta: ${g.suggested}'),
              subtitle: SelectableText(
                g.variants.entries
                    .map((e) => '${e.key} (${e.value})')
                    .join('  ·  '),
              ),
              trailing: TextButton(
                onPressed: () async {
                  final name = await showMergeDialog(
                    context,
                    g.variants.keys.toList(),
                    suggested: g.suggested,
                  );
                  if (name != null) onMerge(g.variants.keys.toList(), name);
                },
                child: const Text('Unificar'),
              ),
            ),
        ],
      ),
    );
  }
}
