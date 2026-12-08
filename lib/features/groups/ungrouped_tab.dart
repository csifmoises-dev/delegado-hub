// lib/features/groups/ungrouped_tab.dart
import 'package:material_ui/material_ui.dart';

import '../census/census_form_page.dart';
import '../census/census_person.dart';
import '../census/census_source.dart';
import 'group_members.dart';
import 'group_model.dart';
import 'groups_pdf.dart';

/// Afiliados activos que no encajan en ningún grupo con filtros.
List<CensusPerson> ungroupedPeople(
  List<CensusPerson> people,
  List<Group> groups,
) {
  final active = groups.where((g) => !g.legacy && !g.coversAll).toList();
  return [
    for (final p in people)
      if (p.isActive && !active.any((g) => belongsTo(g, p))) p,
  ]..sort((a, b) => a.name.compareTo(b.name));
}

class UngroupedTab extends StatelessWidget {
  const UngroupedTab({super.key, required this.people, required this.groups});

  final List<CensusPerson> people;
  final List<Group> groups;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) {
      return const Center(child: Text('Censo no cargado todavía.'));
    }
    final list = ungroupedPeople(people, groups);
    if (list.isEmpty) {
      return const Center(child: Text('Todos los afiliados tienen grupo.'));
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${list.length} afiliados activos sin ningún grupo',
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => exportUngroupedPdf(list),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('PDF'),
              ),
            ],
          ),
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