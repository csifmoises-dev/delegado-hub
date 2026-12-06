// lib/features/census/census_quick_actions.dart
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../channels/whatsapp_business_opener.dart';

/// Devuelve solo dígitos con prefijo de país (+34 por defecto) o '' si no es válido.
String phoneDigits(String raw) {
  var d = raw.split(RegExp(r'[/;,]')).first.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.length == 9) d = '34$d';
  return d.length >= 11 ? d : '';
}

/// Botones Llamar y WhatsApp Business junto a cada persona.
class CensusQuickActions extends StatelessWidget {
  const CensusQuickActions({super.key, required this.phone});

  final String phone;

  Future<void> _run(
    BuildContext context,
    Future<bool> Function() action,
    String error,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await action();
    } catch (_) {}
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = phoneDigits(phone);
    if (digits.isEmpty) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Llamar',
          visualDensity: VisualDensity.compact,
          icon: Icon(Icons.call, color: color),
          onPressed: () => _run(
            context,
            () => launchUrl(
              Uri.parse('tel:+$digits'),
              mode: LaunchMode.externalApplication,
            ),
            'No se pudo abrir el teléfono.',
          ),
        ),
        IconButton(
          tooltip: 'WhatsApp Business',
          visualDensity: VisualDensity.compact,
          icon: FaIcon(FontAwesomeIcons.whatsapp, color: color, size: 22),
          onPressed: () => _run(
            context,
            () => openWhatsappBusiness(digits),
            'WhatsApp Business no está instalado en este dispositivo.',
          ),
        ),
      ],
    );
  }
}
