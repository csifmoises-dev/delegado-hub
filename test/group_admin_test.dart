import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/groups/group_model.dart';
import 'package:delegado_hub/features/inbox/group_proposer.dart';

void main() {
  final groups = [
    for (final e in [['a', 'Administrativo/a'], ['b', 'FEA Urología'], ['c', 'Enfermero/a']])
      Group(id: e[0], name: e[1], categories: [e[1]], telegramChatId: '-100${e[0]}'),
  ];
  Set<String> names(Proposal p) => {for (final g in p.groups) g.name};

  test('con caracter administrativo no activa Administrativo/a', () {
    final p = proposeFor('CONCURSO DE TRASLADOS FEA UROLOGÍA. Se resuelve con carácter administrativo y no judicial', groups);
    expect(names(p), {'FEA Urología'});
  });

  test('de caracter administrativo tampoco', () {
    final p = proposeFor('Enfermero/a: recurso de carácter administrativa', groups);
    expect(names(p), {'Enfermero/a'});
  });

  test('Bolsa de Administrativo/a sigue funcionando', () {
    final p = proposeFor('Bolsa de Administrativo/a', groups);
    expect(names(p), contains('Administrativo/a'));
  });
}