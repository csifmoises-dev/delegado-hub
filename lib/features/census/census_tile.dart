// lib/features/census/census_tile.dart
import 'package:material_ui/material_ui.dart';

import 'census_jubilados_page.dart' show esJubilado;
import 'census_person.dart';
import 'census_quick_actions.dart';

class CensusTile extends StatelessWidget {
  const CensusTile({super.key, required this.person, required this.onTap});

  final CensusPerson person;
  final VoidCallback onTap;

  String get _initials {
    final parts = person.name
        .split(RegExp(r'[\s,]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final second = parts.length > 1 ? parts[1][0] : '';
    return (parts[0][0] + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final contact = [
      person.dni,
      person.phone,
      person.email,
    ].where((e) => e.isNotEmpty).join('  ·  ');
    final tags = [
      person.get(CensusKeys.category),
      person.get(CensusKeys.link),
      person.get(CensusKeys.center),
      person.get(CensusKeys.service),
    ].where((e) => e.isNotEmpty).toList();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.primary.withValues(alpha: 0.15)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    child: Text(_initials),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          person.name,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (contact.isNotEmpty)
                          Text(contact, style: text.bodySmall),
                      ],
                    ),
                  ),
                  if (esJubilado(person))
                    Chip(
                      label: const Text('JUBILADO'),
                      backgroundColor: Colors.orange.withValues(alpha: 0.25),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (!esJubilado(person) && !person.isActive)
                    Chip(
                      label: const Text('BAJA'),
                      backgroundColor: cs.secondary.withValues(alpha: 0.15),
                      visualDensity: VisualDensity.compact,
                    ),
                  CensusQuickActions(phone: person.phone),
                  Icon(Icons.chevron_right, color: cs.primary),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in tags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(t, style: text.labelMedium),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
