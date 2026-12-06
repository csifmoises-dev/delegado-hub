// lib/features/inbox/pending_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';

import 'inbox_item.dart';

const pendingMax = 50;
const pendingDays = 7;

String pendingId(InboxItem i) => '${i.chatId}_${i.messageId}';

class PendingEntry {
  const PendingEntry({
    required this.id,
    required this.item,
    required this.createdAt,
  });

  final String id;
  final InboxItem item;
  final DateTime createdAt;
}

class SaveReport {
  const SaveReport({
    required this.saved,
    required this.skippedFull,
    required this.handled,
  });

  final int saved;
  final int skippedFull;

  /// updateId de los mensajes ya guardados (nuevos o repetidos).
  final Set<int> handled;
}

/// Pendientes guardados en Firestore: solo referencia y texto, sin archivos.
class PendingRepository {
  final _col = FirebaseFirestore.instance.collection('pending');

  Future<void> purgeExpired() async {
    final old = await _col
        .where('expiresAt', isLessThan: Timestamp.now())
        .get();
    if (old.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final d in old.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  Future<List<PendingEntry>> loadAll() async {
    final s = await _col.get();
    final list = <PendingEntry>[];
    for (final d in s.docs) {
      final m = d.data();
      final ts = m['createdAt'];
      list.add(
        PendingEntry(
          id: d.id,
          createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
          item: InboxItem(
            updateId: 0,
            chatId: (m['chatId'] as num).toInt(),
            messageId: (m['messageId'] as num).toInt(),
            senderId: (m['senderId'] as num?)?.toInt() ?? 0,
            senderName: (m['senderName'] as String?) ?? '',
            text: (m['text'] as String?) ?? '',
            fileLabel: (m['fileLabel'] as String?) ?? '',
          ),
        ),
      );
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<SaveReport> saveNew(
    List<InboxItem> items,
    Set<String> existingIds,
  ) async {
    final known = {...existingIds};
    final handled = <int>{};
    var saved = 0;
    var full = 0;
    final now = DateTime.now();
    for (final i in items) {
      final id = pendingId(i);
      if (known.contains(id)) {
        handled.add(i.updateId);
        continue;
      }
      if (known.length >= pendingMax) {
        full++;
        continue;
      }
      await _col.doc(id).set({
        'chatId': i.chatId,
        'messageId': i.messageId,
        'senderId': i.senderId,
        'senderName': i.senderName,
        'text': i.text,
        'fileLabel': i.fileLabel,
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(
          now.add(const Duration(days: pendingDays)),
        ),
      });
      known.add(id);
      handled.add(i.updateId);
      saved++;
    }
    return SaveReport(saved: saved, skippedFull: full, handled: handled);
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}