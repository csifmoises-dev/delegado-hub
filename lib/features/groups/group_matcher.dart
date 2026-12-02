import '../contacts/contact_model.dart';
import '../contacts/name_mappings.dart';
import 'group_model.dart';

bool _matchesCategory(Contact c, String category, List<String> values) {
  switch (category) {
    case catLabels:
      return c.labels.any(values.contains);
    case catCenter:
      return c.center != null && values.contains(c.center);
    case catPosition:
      return c.position != null && values.contains(c.position);
    case catContract:
      return c.contract != null && values.contains(c.contract);
    default:
      return false;
  }
}

bool matchesGroup(Contact c, Group g) {
  final active = g.criteria.entries.where((e) => e.value.isNotEmpty);
  if (active.isEmpty) return false;
  return active.every((e) => _matchesCategory(c, e.key, e.value));
}

List<Contact> membersOf(Group g, Iterable<Contact> contacts) =>
    contacts.where((c) => matchesGroup(c, g)).toList();
