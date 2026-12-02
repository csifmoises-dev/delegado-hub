// lib/features/inbox/allowed_users_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// IDs de Telegram autorizados a enviar carteles al bot.
class AllowedUsersRepository {
  final _doc =
      FirebaseFirestore.instance.collection('categories').doc('telegram_users');

  Future<Set<int>> load() async {
    final s = await _doc.get();
    final v = s.data()?['ids'];
    return v is List ? v.whereType<num>().map((e) => e.toInt()).toSet() : {};
  }

  Future<void> add(int id) =>
      _doc.set({'ids': FieldValue.arrayUnion([id])}, SetOptions(merge: true));
}
