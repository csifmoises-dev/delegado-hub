// lib/features/settings/settings_page.dart
import 'package:material_ui/material_ui.dart';

import '../channels/channel_sender.dart';
import '../channels/telegram_sender.dart';
import '../inbox/auto_settings.dart';
import 'bot_token_store.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _store = BotTokenStore();
  final _token = TextEditingController();
  final _chat = TextEditingController();
  bool _busy = false;
  bool _loaded = false;
  bool _hasSaved = false;
  bool _auto = false;
  int _delay = 5;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _token.dispose();
    _chat.dispose();
    super.dispose();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _load() async {
    try {
      final t = await _store.read();
      final c = await _store.readChat();
      final cfg = await AutoSettings.load();
      if (!mounted) return;
      setState(() {
        _token.text = t;
        _chat.text = c;
        _hasSaved = t.isNotEmpty;
        _auto = cfg.enabled;
        _delay = const [0, 1, 5, 10, 30].contains(cfg.generalDelayMin)
            ? cfg.generalDelayMin
            : 5;
        _loaded = true;
      });
    } catch (_) {
      _toast('No se pudo leer el almacén seguro. No se guardará nada.');
    }
  }

  Future<void> _saveAll() async {
    try {
      final ok = await _store.save(_token.text);
      if (!ok) {
        _toast('El token está vacío: no se guarda.');
        return;
      }
      if (_chat.text.trim().isNotEmpty) {
        await _store.saveChat(_chat.text);
      }
      final back = await _store.read();
      final cloud = await _store.saveCloud(_token.text);
      if (mounted) setState(() => _hasSaved = back.isNotEmpty);
      _toast(
        back.isNotEmpty
            ? cloud
                  ? 'Token y canal guardados (dispositivo y nube)'
                  : 'Token y canal guardados en este dispositivo (en la nube solo guarda el Master)'
            : 'No se pudo verificar el guardado.',
      );
    } catch (_) {
      _toast('No se pudo guardar el token.');
    }
  }

  Future<void> _saveAuto(bool on, int delay) async {
    try {
      await AutoSettings.save(enabled: on, generalDelayMin: delay);
      if (!mounted) return;
      setState(() {
        _auto = on;
        _delay = delay;
      });
      _toast(
        on ? 'Envío automático activado.' : 'Envío automático desactivado.',
      );
    } catch (_) {
      _toast('No se pudo guardar (solo el Master puede cambiarlo).');
    }
  }

  Future<void> _sendTest() async {
    setState(() => _busy = true);
    final result = await TelegramSender(_token.text.trim()).send(
      const OutgoingMessage(text: 'Mensaje de prueba de Delegado Hub'),
      _chat.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _toast(result.ok ? 'Mensaje enviado' : (result.error ?? 'Error'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Bot de Telegram',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            !_loaded
                ? 'Leyendo token guardado…'
                : _hasSaved
                ? 'Hay un token guardado en este dispositivo.'
                : 'No hay token guardado en este dispositivo.',
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _token,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Token del bot'),
          ),
          const SizedBox(height: 24),
          const Text(
            'Envío automático',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enviar solos los carteles seguros'),
            subtitle: const Text(
              'Compartidos desde WhatsApp, añadidos en Pendientes o arrastrados a Redactar con el mensaje vacío. Lo dudoso o fallido queda en Pendientes.',
            ),
            value: _auto,
            onChanged: _loaded ? (on) => _saveAuto(on, _delay) : null,
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text('Aviso general: esperar'),
              DropdownButton<int>(
                value: _delay,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('0 min')),
                  DropdownMenuItem(value: 1, child: Text('1 min')),
                  DropdownMenuItem(value: 5, child: Text('5 min')),
                  DropdownMenuItem(value: 10, child: Text('10 min')),
                  DropdownMenuItem(value: 30, child: Text('30 min')),
                ],
                onChanged: _loaded
                    ? (v) {
                        if (v != null) _saveAuto(_auto, v);
                      }
                    : null,
              ),
              const Text('antes de enviar (se puede cancelar)'),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Mensaje de prueba',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _chat,
            decoration: const InputDecoration(
              labelText: 'ID del canal de prueba (-100... o @canal)',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _loaded ? _saveAll : null,
                child: const Text('Guardar token y canal'),
              ),
              ElevatedButton(
                onPressed: _busy ? null : _sendTest,
                child: const Text('Enviar prueba'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
