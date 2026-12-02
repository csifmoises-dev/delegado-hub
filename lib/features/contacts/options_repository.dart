// lib/features/contacts/options_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class OptionsRepository {
  final DocumentReference<Map<String, dynamic>> _doc =
      FirebaseFirestore.instance.collection('categories').doc('options');

  Future<Map<String, List<String>>> load() async {
    final data = (await _doc.get()).data();
    final out = <String, List<String>>{};
    data?.forEach((k, v) {
      if (v is List) out[k] = v.whereType<String>().toList();
    });
    return out;
  }

  Future<void> save(Map<String, List<String>> options) => _doc.set(options);
}