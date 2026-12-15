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
    this.ocrText = '',
    this.sentTo = const {},
    this.autoEligible = false,
    this.autoState = '',
    this.autoAt,
    this.autoTargets = const [],
    this.autoNote = '',
    this.autoProgress = 0,
    this.claimBy = '',
    this.claimUntil,
  });

  final String id;
  final InboxItem item;
  final DateTime createdAt;

  /// Texto leído del cartel (solo para proponer grupos; no se envía).
  final String ocrText;

  /// Ids de los grupos a los que ya se envió (los reintentos los saltan).
  final Set<String> sentTo;

  /// Entró con el envío automático activado.
  final bool autoEligible;

  /// '', scheduled, sending, doubt, error, cancelled.
  final String autoState;
  final DateTime? autoAt;
  final List<String> autoTargets;
  final String autoNote;
  final int autoProgress;
  final String claimBy;
  final DateTime? claimUntil;

  bool get autoBusy => autoState == 'scheduled' || autoState == 'sending';

  PendingEntry copyWith({Set<String>? sentTo, List<String>? autoTargets}) =>
      PendingEntry(
        id: id,
        item: item,
        createdAt: createdAt,
        ocrText: ocrText,
        sentTo: sentTo ?? this.sentTo,
        autoEligible: autoEligible,
        autoState: autoState,
        autoAt: autoAt,
        autoTargets: autoTargets ?? this.autoTargets,
        autoNote: autoNote,
        autoProgress: autoProgress,
        claimBy: claimBy,
        claimUntil: claimUntil,
      );

  PendingEntry withSent(Iterable<String> ids) =>
      copyWith(sentTo: {...sentTo, ...ids});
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

  Future<int> count() async => (await _col.count().get()).count ?? 0;

  Future<List<PendingEntry>> loadAll() async {
    final s = await _col.get();
    final list = <PendingEntry>[];
    for (final d in s.docs) {
      final m = d.data();
      final ts = m['createdAt'];
      final at = m['autoAt'];
      final cu = m['claimUntil'];
      list.add(
        PendingEntry(
          id: d.id,
          createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
          ocrText: (m['ocrText'] as String?) ?? '',
          sentTo: m['sentTo'] is List
              ? {...(m['sentTo'] as List).whereType<String>()}
              : <String>{},
          autoEligible: m['autoEligible'] == true,
          autoState: (m['autoState'] as String?) ?? '',
          autoAt: at is Timestamp ? at.toDate() : null,
          autoTargets: m['autoTargets'] is List
              ? [...(m['autoTargets'] as List).whereType<String>()]
              : <String>[],
          autoNote: (m['autoNote'] as String?) ?? '',
          autoProgress: (m['autoProgress'] as num?)?.toInt() ?? 0,
          claimBy: (m['claimBy'] as String?) ?? '',
          claimUntil: cu is Timestamp ? cu.toDate() : null,
          item: InboxItem(
            updateId: 0,
            chatId: (m['chatId'] as num).toInt(),
            messageId: (m['messageId'] as num).toInt(),
            senderId: (m['senderId'] as num?)?.toInt() ?? 0,
            senderName: (m['senderName'] as String?) ?? '',
            text: (m['text'] as String?) ?? '',
            fileLabel: (m['fileLabel'] as String?) ?? '',
            fileId: (m['fileId'] as String?) ?? '',
          ),
        ),
      );
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> _put({
    String fileId = '',
    required int chatId,
    required int messageId,
    required int senderId,
    required String senderName,
    required String text,
    required String fileLabel,
    String ocrText = '',
    bool autoEligible = false,
  }) {
    final now = DateTime.now();
    return _col.doc('${chatId}_$messageId').set({
      'chatId': chatId,
      'messageId': messageId,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'fileLabel': fileLabel,
      'fileId': fileId,
      'ocrText': ocrText,
      'autoEligible': autoEligible,
      'createdAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(
        now.add(const Duration(days: pendingDays)),
      ),
    });
  }

  /// Guarda un mensaje ya subido al canal Almacén (compartido desde el móvil).
  Future<void> addStored({
    String fileId = '',
    required int chatId,
    required int messageId,
    required String text,
    required String fileLabel,
    required String author,
    String ocrText = '',
    bool autoEligible = false,
  }) => _put(
    chatId: chatId,
    messageId: messageId,
    senderId: 0,
    senderName: author,
    text: text,
    fileLabel: fileLabel,
    fileId: fileId,
    ocrText: ocrText,
    autoEligible: autoEligible,
  );

  Future<SaveReport> saveNew(
    List<InboxItem> items,
    Set<String> existingIds,
  ) async {
    final known = {...existingIds};
    final handled = <int>{};
    var saved = 0;
    var full = 0;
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
      await _put(
        chatId: i.chatId,
        messageId: i.messageId,
        senderId: i.senderId,
        senderName: i.senderName,
        text: i.text,
        fileLabel: i.fileLabel,
        fileId: i.fileId,
      );
      known.add(id);
      handled.add(i.updateId);
      saved++;
    }
    return SaveReport(saved: saved, skippedFull: full, handled: handled);
  }

  /// Anota los grupos a los que ya llegó el mensaje (no se borra el pendiente).
  Future<void> markSent(String id, List<String> groupIds) =>
      _col.doc(id).update({'sentTo': FieldValue.arrayUnion(groupIds)});

  /// Estado del envío automático de un pendiente.
  Future<void> setAuto(String id, Map<Object, Object?> data) =>
      _col.doc(id).update(data);

  /// Reserva el envío de un pendiente para este dispositivo (evita duplicados).
  Future<bool> claim(String id, String who, int seconds) async {
    final ref = _col.doc(id);
    return FirebaseFirestore.instance.runTransaction<bool>((tx) async {
      final s = await tx.get(ref);
      final m = s.data();
      if (m == null) return false;
      final st = (m['autoState'] as String?) ?? '';
      if (st != '' && st != 'scheduled' && st != 'sending') return false;
      final cu = m['claimUntil'];
      final by = (m['claimBy'] as String?) ?? '';
      if (cu is Timestamp && cu.toDate().isAfter(DateTime.now()) && by != who) {
        return false;
      }
      tx.update(ref, {
        'claimBy': who,
        'claimUntil': Timestamp.fromDate(
          DateTime.now().add(Duration(seconds: seconds)),
        ),
      });
      return true;
    });
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}