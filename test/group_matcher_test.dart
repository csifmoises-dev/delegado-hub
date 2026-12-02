import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/contacts/contact_model.dart';
import 'package:delegado_hub/features/contacts/name_mappings.dart';
import 'package:delegado_hub/features/groups/group_matcher.dart';
import 'package:delegado_hub/features/groups/group_model.dart';

void main() {
  const contacts = [
    Contact(name: 'A', labels: ['ENFERMEROS'], center: 'H. VALME', position: 'TCAE', contract: 'INTERINO'),
    Contact(name: 'B', labels: ['HOSPITAL'], center: 'H. VALME', position: 'CELADOR', contract: 'FIJO'),
    Contact(name: 'C', labels: [], center: 'HAR LEBRIJA', position: 'TCAE', contract: 'INTERINO'),
  ];

  test('cruza categorías (AND) y valores (OR)', () {
    const g = Group(id: '1', name: 'TCAE Valme', criteria: {
      catCenter: ['H. VALME'],
      catPosition: ['TCAE'],
    });
    expect(membersOf(g, contacts).map((c) => c.name), ['A']);

    const g2 = Group(id: '2', name: 'Interinos', criteria: {
      catContract: ['INTERINO'],
    });
    expect(membersOf(g2, contacts).length, 2);
  });

  test('grupo sin criterios no tiene miembros', () {
    const g = Group(id: '3', name: 'Vacío', criteria: {});
    expect(membersOf(g, contacts), isEmpty);
  });
}
