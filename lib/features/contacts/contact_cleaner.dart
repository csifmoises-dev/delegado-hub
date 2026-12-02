import 'contact_model.dart';
import 'name_mappings.dart';

List<Contact> applyMappings(List<Contact> contacts, NameMappings m) {
  String? one(String cat, String? v) => v == null ? null : m.apply(cat, v);
  return contacts.map((c) {
    final labels = <String>[];
    for (final l in c.labels) {
      final mapped = m.apply(catLabels, l);
      if (!labels.contains(mapped)) labels.add(mapped);
    }
    return Contact(
      name: c.name,
      labels: labels,
      center: one(catCenter, c.center),
      position: one(catPosition, c.position),
      contract: one(catContract, c.contract),
    );
  }).toList();
}
