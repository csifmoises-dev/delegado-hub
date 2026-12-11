// lib/features/inbox/inbox_item.dart

class InboxItem {
  const InboxItem({
    required this.updateId,
    required this.chatId,
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.fileLabel,
    this.fileId = '',
  });

  final int updateId;
  final int chatId;
  final int messageId;
  final int senderId;
  final String senderName;
  final String text;
  final String fileLabel;
  final String fileId;

  /// Devuelve null si no es un mensaje privado.
  static InboxItem? fromUpdate(Map<String, dynamic> u) {
    final m = u['message'];
    if (m is! Map) return null;
    final chat = m['chat'];
    final from = m['from'];
    if (chat is! Map || chat['type'] != 'private' || from is! Map) return null;
    var file = '';
    var fileId = '';
    final doc = m['document'];
    if (doc is Map) {
      file = (doc['file_name'] as String?) ?? 'Archivo';
      fileId = (doc['file_id'] as String?) ?? '';
    }
    final ph = m['photo'];
    if (ph is List && ph.isNotEmpty) {
      file = 'Imagen';
      final last = ph.last;
      if (last is Map) fileId = (last['file_id'] as String?) ?? '';
    }
    return InboxItem(
      updateId: (u['update_id'] as num).toInt(),
      chatId: (chat['id'] as num).toInt(),
      messageId: (m['message_id'] as num).toInt(),
      senderId: (from['id'] as num).toInt(),
      senderName: (from['first_name'] as String?) ?? '',
      text: ((m['caption'] ?? m['text']) as String?) ?? '',
      fileLabel: file,
      fileId: fileId,
    );
  }
}
