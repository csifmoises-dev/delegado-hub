// lib/features/channels/whatsapp_share_sender.dart
import 'package:url_launcher/url_launcher.dart';
import 'channel_sender.dart';

const whatsappMaxText = 4000;

class WhatsappShareSender implements ChannelSender {
  /// En WhatsApp el destino lo elige la persona: `destination` se ignora.
  @override
  Future<SendResult> send(OutgoingMessage message, String destination) async {
    final text = message.text.trim();
    if (text.isEmpty) return const SendResult.fail('El mensaje está vacío.');
    if (text.length > whatsappMaxText) {
      return const SendResult.fail('El texto es demasiado largo para WhatsApp.');
    }
    try {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return ok
          ? const SendResult.ok()
          : const SendResult.fail('No se pudo abrir WhatsApp.');
    } catch (_) {
      return const SendResult.fail('No se pudo abrir WhatsApp.');
    }
  }
}