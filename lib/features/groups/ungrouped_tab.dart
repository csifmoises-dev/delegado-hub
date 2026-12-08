// lib/features/groups/ungrouped_tab.dart
import 'package:material_ui/material_ui.dart';

import '../census/census_form_page.dart';
import '../census/census_person.dart';
import '../census/census_source.dart';
import 'group_members.dart';
import 'group_model.dart';

class UngroupedTab extends StatelessWidget {
  const UngroupedTab({super.key, required this.people, required this.groups});

  final List<CensusPerson> people;
  final List<Group> groups;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) {
      return const Center(child: Text('Censo no cargado todavía.'));
    }
    final active = groups.where((g) => !g.legacy && !g.coversAll).toList();
    final list = [
      for (final p in people)
        if (p.isActive && !active.any((g) => belongsTo(g, p))) p,
    ]..sort((a, b) => a.name.compareTo(b.name));
    if (list.isEmpty) {
      return const Center(child: Text('Todos los afiliados tienen grupo.'));
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text('${list.length} afiliados activos sin ningún grupo'),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final p = list[i];
              final cats = p.allCategories;
              final center = p.get(CensusKeys.center);
              return ListTile(
                dense: true,
                title: Text(p.name),
                subtitle: Text(
                  '${cats.isEmpty ? "Sin categoría" : cats.join("; ")}'
                  '${center.isEmpty ? "" : "  ·  $center"}',
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CensusFormPage(
                      person: p,
                      source: censusSources.first,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}