import 'package:cloud_firestore/cloud_firestore.dart';
import 'name_mappings.dart';

class MappingsRepository {
  final DocumentReference<Map<String, dynamic>> _doc = FirebaseFirestore
      .instance
      .collection('categories')
      .doc('name_mappings');

  Future<NameMappings> load() async {
    final data = (await _doc.get()).data();
    return data == null ? NameMappings() : NameMappings.fromJson(data);
  }

  Future<void> save(NameMappings m) => _doc.set(m.toJson());
}
