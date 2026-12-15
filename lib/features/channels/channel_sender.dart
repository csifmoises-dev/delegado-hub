// lib/features/channels/channel_sender.dart
import 'dart:typed_data';

class Attachment {
  const Attachment({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  bool get isImage {
    final n = name.toLowerCase();
    return n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png');
  }
}

class OutgoingMessage {
  const OutgoingMessage({required this.text, this.attachments = const []});

  final String text;
  final List<Attachment> attachments;
}

/// Referencia (file_id de Telegram) a un adjunto ya enviado.
class SentFile {
  const SentFile({required this.id, required this.thumb, required this.label});

  final String id;
  final String thumb;
  final String label;
}

class SendResult {
  const SendResult.ok({this.files = const []}) : ok = true, error = null;
  const SendResult.fail(this.error) : ok = false, files = const [];

  final bool ok;
  final String? error;

  /// Adjuntos enviados, en el mismo orden (solo Telegram).
  final List<SentFile> files;
}

abstract class ChannelSender {
  Future<SendResult> send(OutgoingMessage message, String destination);
}