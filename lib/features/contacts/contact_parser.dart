import 'contact_model.dart';
import 'csv_reader.dart';

const _ignoredLabels = {'* myContacts'};

List<Contact> parseContacts(String csvText) {
  final rows = readCsv(csvText);
  if (rows.length < 2) return [];
  final header = rows.first.map((h) => h.trim()).toList();

  int col(String name) => header.indexOf(name);
  final iFirst = col('First Name');
  final iMiddle = col('Middle Name');
  final iLast = col('Last Name');
  final iOrg = col('Organization Name');
  final iTitle = col('Organization Title');
  final iNotes = col('Notes');
  final iLabels = col('Labels');

  String cell(List<String> r, int i) =>
      (i >= 0 && i < r.length) ? r[i].trim() : '';
  String? orNull(String s) => s.isEmpty ? null : s;

  final contacts = <Contact>[];
  for (final r in rows.skip(1)) {
    final name = [cell(r, iFirst), cell(r, iMiddle), cell(r, iLast)]
        .where((p) => p.isNotEmpty)
        .join(' ');
    final labels = cell(r, iLabels)
        .split(':::')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !_ignoredLabels.contains(l))
        .toList();
    contacts.add(Contact(
      name: name.isEmpty ? '(sin nombre)' : name,
      labels: labels,
      center: orNull(cell(r, iOrg)),
      position: orNull(cell(r, iTitle)),
      contract: orNull(cell(r, iNotes)),
    ));
  }
  return contacts;
}
