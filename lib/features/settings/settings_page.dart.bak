// lib/features/settings/settings_page.dart
import 'package:material_ui/material_ui.dart';

import '../channels/channel_sender.dart';
import '../channels/telegram_sender.dart';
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
      if (!mounted) return;
      setState(() {
        _token.text = t;
        _chat.text = c;
        _hasSaved = t.isNotEmpty;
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
      if (mounted) setState(() => _hasSaved = back.isNotEmpty);
      _toast(
        back.isNotEmpty
            ? 'Token y canal guardados en este dispositivo'
            : 'No se pudo verificar el guardado.',
      );
    } catch (_) {
      _toast('No se pudo guardar el token.');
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
