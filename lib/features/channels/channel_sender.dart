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

class SendResult {
  const SendResult.ok()
      : ok = true,
        error = null;
  const SendResult.fail(this.error) : ok = false;

  final bool ok;
  final String? error;
}

abstract class ChannelSender {
  Future<SendResult> send(OutgoingMessage message, String destination);
}