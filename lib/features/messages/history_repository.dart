// lib/features/messages/history_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Adjunto enviado: solo referencias de Telegram, nunca el archivo.
class HistoryFile {
  const HistoryFile({
    required this.id,
    required this.thumb,
    required this.label,
  });

  final String id;
  final String thumb;
  final String label;

  Map<String, String> toJson() => {'id': id, 'thumb': thumb, 'label': label};
}

class HistoryEntry {
  const HistoryEntry({
    required this.text,
    required this.author,
    required this.sentAt,
    required this.results,
    this.sentTo = const [],
    this.failedTo = const [],
    this.files = const [],
  });

  final String text;
  final String author;
  final DateTime? sentAt;

  /// nombre del grupo -> true si se envió bien (puede venir resumido)
  final Map<String, bool> results;

  /// Lista completa de grupos (envíos nuevos; vacía en los antiguos).
  final List<String> sentTo;
  final List<String> failedTo;
  final List<HistoryFile> files;

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    final raw = json['results'];
    final results = <String, bool>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (k is String && v is bool) results[k] = v;
      });
    }
    List<String> strs(Object? v) => v is List
        ? [
            for (final x in v)
              if (x is String) x,
          ]
        : const [];
    final files = <HistoryFile>[];
    final rf = json['files'];
    if (rf is List) {
      for (final x in rf) {
        if (x is Map) {
          files.add(
            HistoryFile(
              id: (x['id'] as String?) ?? '',
              thumb: (x['thumb'] as String?) ?? '',
              label: (x['label'] as String?) ?? '',
            ),
          );
        }
      }
    }
    final ts = json['sentAt'];
    return HistoryEntry(
      text: (json['text'] as String?) ?? '',
      author: (json['author'] as String?) ?? '',
      sentAt: ts is Timestamp ? ts.toDate() : null,
      results: results,
      sentTo: strs(json['sentTo']),
      failedTo: strs(json['failedTo']),
      files: files,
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
    List<String> sentTo = const [],
    List<String> failedTo = const [],
    List<HistoryFile> files = const [],
  }) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sin sesión');
    return _col.add({
      'text': text,
      'author': author,
      'userId': uid,
      'sentAt': FieldValue.serverTimestamp(),
      'results': results,
      'sentTo': sentTo,
      'failedTo': failedTo,
      'files': [for (final f in files) f.toJson()],
    });
  }
}