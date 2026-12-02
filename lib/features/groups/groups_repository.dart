// lib/features/groups/groups_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'group_model.dart';

class GroupsRepository {
  final _col = FirebaseFirestore.instance.collection('groups');

  Stream<List<Group>> watchAll() => _col.orderBy('name').snapshots().map(
        (s) => s.docs.map((d) => Group.fromJson(d.id, d.data())).toList(),
      );

  Future<void> save(Group g) async {
    if (g.id.isEmpty) {
      await _col.add(g.toJson());
    } else {
      await _col.doc(g.id).set(g.toJson());
    }
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}