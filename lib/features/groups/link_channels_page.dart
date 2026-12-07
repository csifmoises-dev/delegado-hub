// lib/features/groups/link_channels_page.dart
import 'package:material_ui/material_ui.dart';

import '../channels/channel_detector.dart';
import '../settings/bot_token_store.dart';
import 'group_model.dart';
import 'groups_repository.dart';

class LinkChannelsPage extends StatefulWidget {
  const LinkChannelsPage({super.key});

  @override
  State<LinkChannelsPage> createState() => _LinkChannelsPageState();
}

class _LinkChannelsPageState extends State<LinkChannelsPage> {
  final _repo = GroupsRepository();
  final _choice = <String, String?>{};
  List<Group> _groups = [];
  List<DetectedChannel> _channels = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = (await BotTokenStore().read()).trim();
      if (token.isEmpty) throw Exception('Falta el token del bot en Ajustes.');
      final groups = await _repo.watchAll().first;
      final found = await ChannelDetector(token).fetch();
      final linked = {for (final g in groups) g.telegramChatId};
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _channels = [
          for (final c in found)
            if (!linked.contains(c.id)) c,
        ];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo detectar: $e';
      });
    }
  }

  Future<void> _link(DetectedChannel c) async {
    final gid = _choice[c.id];
    if (gid == null) return;
    final g = _groups.firstWhere((x) => x.id == gid);
    try {
      await _repo.save(
        Group(
          id: g.id,
          name: g.name,
          areas: g.areas,
          centers: g.centers,
          categories: g.categories,
          links: g.links,
          telegramChatId: c.id,
          inviteLink: g.inviteLink,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${c.title}" vinculado a ${g.name}')),
      );
      _choice.remove(c.id);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar.')),
      );
    }
  }

  Widget _tile(DetectedChannel c) {
    final free = [
      for (final g in _groups)
        if (g.telegramChatId.isEmpty && !g.legacy) g,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('ID ${c.id}', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _choice[c.id],
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Vincular a grupo'),
              items: [
                for (final g in free)
                  DropdownMenuItem(value: g.id, child: Text(g.name)),
              ],
              onChanged: (v) => setState(() => _choice[c.id] = v),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _choice[c.id] == null ? null : () => _link(c),
              child: const Text('Vincular'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detectar canales'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : _channels.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No hay canales nuevos. Añade el bot como administrador '
                  'del canal, escribe algo en él y pulsa actualizar.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [for (final c in _channels) _tile(c)],
            ),
    );
  }
}
