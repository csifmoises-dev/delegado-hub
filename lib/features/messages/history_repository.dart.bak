// lib/features/messages/history_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HistoryEntry {
  const HistoryEntry({
    required this.text,
    required this.author,
    required this.sentAt,
    required this.results,
  });

  final String text;
  final String author;
  final DateTime? sentAt;

  /// nombre del grupo -> true si se envió bien
  final Map<String, bool> results;

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    final raw = json['results'];
    final results = <String, bool>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (k is String && v is bool) results[k] = v;
      });
    }
    final ts = json['sentAt'];
    return HistoryEntry(
      text: (json['text'] as String?) ?? '',
      author: (json['author'] as String?) ?? '',
      sentAt: ts is Timestamp ? ts.toDate() : null,
      results: results,
    );
  }
}

class HistoryRepository {
  final _col = FirebaseFirestore.instance.collection('history');

  Stream<List<HistoryEntry>> watchRecent() => _col
      .orderBy('sentAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map((d) => HistoryEntry.fromJson(d.data())).toList());

  Future<void> add({
    required String text,
    required String author,
    required Map<String, bool> results,
  }) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sin sesión');
    return _col.add({
      'text': text,
      'author': author,
      'userId': uid,
      'sentAt': FieldValue.serverTimestamp(),
      'results': results,
    });
  }
}