// lib/features/census/census_sort_menu.dart
import 'package:material_ui/material_ui.dart';

import 'census_sort.dart';

class CensusSortMenu extends StatelessWidget {
  const CensusSortMenu({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return PopupMenuButton<String>(
      tooltip: 'Ordenar',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final f in sortFields)
          PopupMenuItem(value: f.$1, child: Text(f.$2)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sort, size: 20, color: color),
            const SizedBox(width: 4),
            Text(
              sortLabel(value),
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}