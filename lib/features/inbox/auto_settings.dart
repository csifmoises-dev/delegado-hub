// lib/features/inbox/auto_settings.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class AutoConfig {
  const AutoConfig({this.enabled = false, this.generalDelayMin = 5});

  final bool enabled;
  final int generalDelayMin;
}

/// Interruptor del envío automático (compartido por todos los dispositivos).
class AutoSettings {
  static final _doc = FirebaseFirestore.instance
      .collection('settings')
      .doc('app');

  static Future<AutoConfig> load() async {
    try {
      final s = await _doc.get();
      final m = s.data();
      if (m == null) return const AutoConfig();
      final d = m['generalDelayMin'];
      var delay = d is num ? d.toInt() : 5;
      if (delay < 0) delay = 0;
      if (delay > 120) delay = 120;
      return AutoConfig(enabled: m['autoSend'] == true, generalDelayMin: delay);
    } catch (_) {
      return const AutoConfig();
    }
  }

  static Future<void> save({
    required bool enabled,
    required int generalDelayMin,
  }) => _doc.set({
    'autoSend': enabled,
    'generalDelayMin': generalDelayMin,
  }, SetOptions(merge: true));
}