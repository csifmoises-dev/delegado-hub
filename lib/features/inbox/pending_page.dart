// lib/features/inbox/pending_page.dart
import 'package:material_ui/material_ui.dart';

import '../groups/group_model.dart';
import '../groups/group_terms.dart';
import '../groups/groups_repository.dart';
import '../messages/history_repository.dart';
import '../settings/bot_token_store.dart';
import 'allowed_users_repository.dart';
import 'inbox_item.dart';
import 'telegram_forwarder.dart';
import 'telegram_inbox.dart';

List<Group> proposeGroups(String text, List<Group> groups) {
  final t = normalizeTerm(text);
  return [
    for (final g in groups)
      if (termsOf(g).any(t.contains)) g,
  ];
}

class PendingPage extends StatefulWidget {
  const PendingPage({super.key, required this.isMaster, required this.author});

  final bool isMaster;
  final String author;

  @override
  State<PendingPage> createState() => _PendingPageState();
}

class _PendingPageState extends State<PendingPage> {
  final _allowedRepo = AllowedUsersRepository();
  final _done = <int>{};
  final _sel = <int, Set<String>>{};
  List<InboxItem> _all = [];
  List<Group> _groups = [];
  Set<int> _allowed = {};
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _toast(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = (await BotTokenStore().read()).trim();
      if (token.isEmpty) throw Exception('Falta el token del bot en Ajustes.');
      final items = await TelegramInbox(token).fetch();
      final allowed = await _allowedRepo.load();
      final groups = await GroupsRepository().watchAll().first;
      if (!mounted) return;
      setState(() {
        _all = items;
        _allowed = allowed;
        _groups = groups;
        for (final i in items) {
          _sel.putIfAbsent(
            i.updateId,
            () => {for (final g in proposeGroups(i.text, groups)) g.id},
          );
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudieron leer los mensajes: $e';
      });
    }
  }

  Future<void> _authorize(int id) async {
    await _allowedRepo.add(id);
    await _load();
  }

  Future<void> _markDone(InboxItem i) async {
    setState(() => _done.add(i.updateId));
    final sorted = [..._all]..sort((a, b) => a.updateId.compareTo(b.updateId));
    int? upTo;
    for (final x in sorted) {
      if (!_done.contains(x.updateId)) break;
      upTo = x.updateId;
    }
    if (upTo == null) return;
    try {
      final token = (await BotTokenStore().read()).trim();
      await TelegramForwarder(token).confirm(upTo + 1);
    } catch (_) {}
  }

  Future<void> _send(InboxItem i) async {
    final ids = _sel[i.updateId] ?? {};
    final groups = _groups.where((g) => ids.contains(g.id)).toList();
    if (groups.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Enviar a estos grupos?'),
        content: Text(groups.map((g) => g.name).join('\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final token = (await BotTokenStore().read()).trim();
      final fwd = TelegramForwarder(token);
      final results = <String, bool>{};
      for (final g in groups) {
        if (g.telegramChatId.isEmpty) {
          results[g.name] = false;
          continue;
        }
        final r = await fwd.copy(
          fromChatId: i.chatId,
          messageId: i.messageId,
          destination: g.telegramChatId,
        );
        results[g.name] = r.ok;
      }
      final label = i.text.isNotEmpty ? i.text : i.fileLabel;
      await HistoryRepository().add(
        text: label,
        author: widget.author,
        results: results,
      );
      final failed = results.entries.where((e) => !e.value).map((e) => e.key);
      _toast(
        failed.isEmpty
            ? 'Enviado a ${results.length} grupos'
            : 'Fallaron: ${failed.join(", ")}',
      );
      await _markDone(i);
    } catch (e) {
      _toast('Error: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _card(InboxItem i) {
    if (!_allowed.contains(i.senderId)) {
      return Card(
        child: ListTile(
          title: Text('Remitente no autorizado: ${i.senderName}'),
          subtitle: Text('ID ${i.senderId}'),
          trailing: widget.isMaster
              ? TextButton(
                  onPressed: () => _authorize(i.senderId),
                  child: const Text('Autorizar'),
                )
              : null,
        ),
      );
    }
    final sel = _sel[i.updateId] ??= {};
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              i.fileLabel.isEmpty ? 'Texto' : i.fileLabel,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              i.text.isEmpty ? '(sin pie: marca los grupos a mano)' : i.text,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in _groups)
                  FilterChip(
                    label: Text(
                      g.telegramChatId.isEmpty
                          ? '${g.name} (sin canal)'
                          : g.name,
                    ),
                    selected: sel.contains(g.id),
                    onSelected: (on) =>
                        setState(() => on ? sel.add(g.id) : sel.remove(g.id)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _busy || sel.isEmpty ? null : () => _send(i),
                  child: Text('Enviar (${sel.length})'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _busy ? null : () => _markDone(i),
                  child: const Text('Descartar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _all.reversed.where((i) => !_done.contains(i.updateId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pendientes'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : items.isEmpty
          ? const Center(child: Text('No hay mensajes pendientes.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [for (final i in items) _card(i)],
            ),
    );
  }
}
