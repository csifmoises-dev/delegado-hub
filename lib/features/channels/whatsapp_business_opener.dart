// lib/features/channels/whatsapp_business_opener.dart
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const _businessPackage = 'com.whatsapp.w4b';

/// En Android abre SOLO WhatsApp Business (false si no está instalado).
/// En otras plataformas usa el enlace normal wa.me.
Future<bool> openWhatsappBusiness(String digits) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await AndroidIntent(
        action: 'action_view',
        data: 'whatsapp://send?phone=$digits',
        package: _businessPackage,
      ).launch();
      return true;
    } catch (_) {
      return false;
    }
  }
  try {
    return await launchUrl(
      Uri.parse('https://wa.me/$digits'),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
