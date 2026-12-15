// lib/features/inbox/pending_page.dart
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../groups/group_model.dart';
import '../groups/groups_repository.dart';
import '../messages/history_repository.dart';
import '../settings/bot_token_store.dart';
import 'allowed_users_repository.dart';
import 'inbox_item.dart';
import 'group_proposer.dart';
import 'pending_repository.dart';
import 'telegram_forwarder.dart';
import 'telegram_inbox.dart';
import 'add_posters.dart';
import 'auto_sender.dart';

String _left(DateTime created) {
  final d = created
      .add(const Duration(days: pendingDays))
      .difference(DateTime.now())
      .inDays;
  return d <= 0 ? 'Caduca hoy' : 'Caduca en $d d';
}

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Minúsculas y sin tildes, para buscar en el desplegable.
String _fold(String s) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñ';
  const to = 'aaaaeeeeiiiioooouuuun';
  var r = s.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    r = r.replaceAll(from[i], to[i]);
  }
  return r;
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
  final _repo = PendingRepository();
  final _sel = <String, Set<String>>{};
  final _shown = <String>{};
  List<PendingEntry> _entries = [];
  List<InboxItem> _blocked = [];
  List<Group> _groups = [];
  int _waiting = 0;
  bool _loading = true;
  bool _busy = false;
  bool _cleaning = false;
  final _marked = <String>{};
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshAuto());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Timer? _timer;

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
      await _repo.purgeExpired();
      var entries = await _repo.loadAll();
      final ok = [
        for (final i in items)
          if (allowed.contains(i.senderId)) i,
      ];
      final blocked = [
        for (final i in items)
          if (!allowed.contains(i.senderId)) i,
      ];
      final report = await _repo.saveNew(ok, {for (final e in entries) e.id});
      if (report.saved > 0) entries = await _repo.loadAll();
      await _confirmHandled(token, items, report.handled);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _blocked = blocked;
        _groups = groups;
        _waiting = report.skippedFull;
        for (final e in entries) {
          _sel.putIfAbsent(
            e.id,
            () => {
              for (final g in proposeGroups(
                '${e.item.text} ${e.ocrText}',
                groups,
              ))
                if (!e.sentTo.contains(g.id)) g.id,
            },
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

  /// Quita de la cola de Telegram lo ya guardado (solo el tramo seguido).
  Future<void> _confirmHandled(
    String token,
    List<InboxItem> items,
    Set<int> handled,
  ) async {
    final sorted = [...items]..sort((a, b) => a.updateId.compareTo(b.updateId));
    int? upTo;
    for (final x in sorted) {
      if (!handled.contains(x.updateId)) break;
      upTo = x.updateId;
    }
    if (upTo == null) return;
    try {
      await TelegramForwarder(token).confirm(upTo + 1);
    } catch (_) {}
  }

  Future<void> _authorize(int id) async {
    await _allowedRepo.add(id);
    await _load();
  }

  /// Descarga el archivo del pendiente y lo muestra (imagen o PDF).
  Future<void> _openFile(PendingEntry e) async {
    final fid = e.item.fileId;
    if (fid.isEmpty) {
      _toast('Este pendiente es anterior y no guardó el archivo. Los nuevos sí se podrán abrir.');
      return;
    }
    setState(() => _busy = true);
    try {
      final token = (await BotTokenStore().read()).trim();
      final dio = Dio();
      final info = await dio.get(
        'https://api.telegram.org/bot$token/getFile',
        queryParameters: {'file_id': fid},
      );
      final path = info.data['result']['file_path'] as String;
      final r = await dio.get<List<int>>(
        'https://api.telegram.org/file/bot$token/$path',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = Uint8List.fromList(r.data ?? []);
      final low = path.toLowerCase();
      final isPdf = low.endsWith('.pdf');
      final isImg = RegExp(r'\.(jpe?g|png|webp|gif)$').hasMatch(low);
      if (!mounted) return;
      if (!isPdf && !isImg) {
        _toast('Este tipo de archivo no se puede mostrar aquí: ${e.item.fileLabel}');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(e.item.fileLabel)),
            body: isPdf
                ? PdfPreview(
                    build: (_) async => bytes,
                    useActions: false,
                    canChangePageFormat: false,
                  )
                : InteractiveViewer(child: Center(child: Image.memory(bytes))),
          ),
        ),
      );
    } on DioException catch (err) {
      _toast('No se pudo descargar: ${err.response?.data ?? err.message}');
    } catch (err) {
      _toast('Error: $err');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _discard(PendingEntry e) async {
    setState(() => _busy = true);
    try {
      await _repo.delete(e.id);
      if (mounted) {
        setState(() {
          _entries = [
            for (final x in _entries)
              if (x.id != e.id) x,
          ];
          _sel.remove(e.id);
        });
      }
    } catch (err) {
      _toast('Error: $err');
    }
    if (mounted) setState(() => _busy = false);
  }

  /// Desplegable con buscador para elegir cualquier grupo.
  Future<void> _pickGroups(PendingEntry e) async {
    final current = _sel[e.id] ??= {};
    final tmp = {...current};
    var query = '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) {
          final q = _fold(query.trim());
          final shown = [
            for (final g in _groups)
              if (q.isEmpty || _fold(g.name).contains(q)) g,
          ];
          return AlertDialog(
            title: const Text('Elegir grupos'),
            content: SizedBox(
              width: 420,
              height: 420,
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Buscar grupo',
                    ),
                    onChanged: (v) => setD(() => query = v),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: shown.isEmpty
                        ? const Center(child: Text('Ningún grupo coincide'))
                        : ListView(
                            children: [
                              for (final g in shown)
                                CheckboxListTile(
                                  dense: true,
                                  value: tmp.contains(g.id),
                                  title: Text(g.name),
                                  subtitle: g.telegramChatId.isEmpty
                                      ? const Text('Sin canal de Telegram')
                                      : null,
                                  onChanged: (on) => setD(
                                    () => on == true
                                        ? tmp.add(g.id)
                                        : tmp.remove(g.id),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text('Aceptar (${tmp.length})'),
              ),
            ],
          );
        },
      ),
    );
    if (accepted == true && mounted) {
      setState(() {
        current
          ..clear()
          ..addAll(tmp);
      });
    }
  }

  /// Si son muchos grupos, una sola línea de historial.
  Map<String, bool> _collapse(Map<String, bool> r) {
    if (r.length <= 12) return r;
    final ok = r.values.where((v) => v).length;
    return {
      'Enviado a $ok de ${r.length} grupos': ok == r.length,
      for (final x in r.entries)
        if (!x.value) x.key: false,
    };
  }

  Future<void> _send(PendingEntry e) async {
    final ids = _sel[e.id] ?? {};
    final all = _groups
        .where((g) => ids.contains(g.id) && !e.sentTo.contains(g.id))
        .toList();
    final groups = [
      for (final g in all)
        if (g.telegramChatId.isNotEmpty) g,
    ];
    final noChannel = all.length - groups.length;
    if (groups.isEmpty) {
      _toast(
        noChannel > 0
            ? 'Los grupos elegidos no tienen canal.'
            : 'Ya se envió a todos los grupos elegidos.',
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Enviar a estos grupos?'),
        content: Text(
          groups.length > 12
              ? 'Aviso general a ${groups.length} canales.'
              : groups.map((g) => g.name).join('\n'),
        ),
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
      final sentIds = <String>[];
      for (final g in groups) {
        final r = await fwd.copy(
          fromChatId: e.item.chatId,
          messageId: e.item.messageId,
          destination: g.telegramChatId,
        );
        results[g.name] = r.ok;
        if (r.ok) sentIds.add(g.id);
      }
      if (sentIds.isNotEmpty) await _repo.markSent(e.id, sentIds);
      final label = e.item.text.isNotEmpty ? e.item.text : e.item.fileLabel;
      await HistoryRepository().add(
        text: label,
        author: widget.author,
        results: _collapse(results),
        sentTo: [for (final x in results.entries) if (x.value) x.key],
        failedTo: [for (final x in results.entries) if (!x.value) x.key],
        files: e.item.fileId.isEmpty
            ? const []
            : [
                HistoryFile(
                  id: e.item.fileId,
                  thumb: e.item.fileLabel.toLowerCase().endsWith('.pdf')
                      ? ''
                      : e.item.fileId,
                  label: e.item.fileLabel,
                ),
              ],
      );
      final failed = results.entries
          .where((x) => !x.value)
          .map((x) => x.key)
          .toList();
      if (failed.isEmpty) {
        await _repo.delete(e.id);
        if (mounted) {
          setState(() {
            _entries = [
              for (final x in _entries)
                if (x.id != e.id) x,
            ];
            _sel.remove(e.id);
          });
        }
        _toast(
          'Enviado a ${results.length} grupos'
          '${noChannel > 0 ? " ($noChannel sin canal)" : ""}',
        );
      } else {
        if (mounted) {
          setState(() {
            _entries = [
              for (final x in _entries)
                if (x.id == e.id) x.withSent(sentIds) else x,
            ];
            _sel[e.id]?.removeAll(sentIds);
          });
        }
        final shown = failed.take(3).join(', ');
        final more = failed.length > 3 ? ' y ${failed.length - 3} más' : '';
        _toast(
          'Fallaron ${failed.length}: $shown$more. Sigue en pendientes; '
          'al reintentar solo se envía a los que faltan.',
        );
      }
    } catch (err) {
      _toast('Error: $err');
    }
    if (mounted) setState(() => _busy = false);
  }
  /// Elige carteles, los sube al canal almacén y los guarda en pendientes.
  Future<void> _addPosters() async {
    setState(() => _busy = true);
    try {
      final msg = await pickAndUploadPosters(widget.author);
      if (msg.isNotEmpty) _toast(msg);
    } catch (err) {
      _toast('Error: $err');
    }
    if (mounted) setState(() => _busy = false);
    await _load();
  }

  /// Borra de pendientes los carteles marcados (solo la referencia en Firestore).
  Future<void> _deleteMarked() async {
    final ids = _marked.toList();
    if (ids.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar de pendientes?'),
        content: Text(
          ids.length == 1
              ? 'Se borrará 1 cartel de la lista.'
              : 'Se borrarán ${ids.length} carteles de la lista.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    var done = 0;
    try {
      for (final id in ids) {
        await _repo.delete(id);
        done++;
      }
    } catch (err) {
      _toast('Error: $err');
    }
    if (mounted) {
      setState(() {
        final gone = ids.take(done).toSet();
        _entries = [
          for (final x in _entries)
            if (!gone.contains(x.id)) x,
        ];
        for (final id in gone) {
          _sel.remove(id);
        }
        _marked.clear();
        _cleaning = false;
        _busy = false;
      });
    }
    _toast('Borrados $done');
  }

  Future<void> _reloadEntries() async {
    try {
      final fresh = await _repo.loadAll();
      if (!mounted) return;
      setState(() => _entries = fresh);
    } catch (_) {}
  }

  Future<void> _refreshAuto() async {
    if (!mounted || _loading || _busy) return;
    if (!AutoSender.watching && !_entries.any((e) => e.autoBusy)) return;
    await _reloadEntries();
  }

  Future<void> _cancelAuto(PendingEntry e) async {
    try {
      await _repo.setAuto(e.id, {'autoState': 'cancelled', 'autoNote': ''});
    } catch (err) {
      _toast('Error: $err');
    }
    await _reloadEntries();
  }

  Widget _autoInfo(PendingEntry e) {
    String t;
    if (e.autoState == 'scheduled') {
      final at = e.autoAt;
      t =
          'Programado${at == null ? "" : " para las ${_hm(at)}"}: ${e.autoNote}.';
    } else if (e.autoState == 'sending') {
      t = '${e.autoNote} (${e.autoProgress} hechos)';
    } else if (e.autoState == 'cancelled') {
      t = 'Envío automático cancelado. Elige los grupos a mano.';
    } else {
      t = e.autoNote;
    }
    if (t.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(child: Text(t, style: const TextStyle(fontSize: 12))),
          if (e.autoState == 'scheduled')
            TextButton(
              onPressed: _busy ? null : () => _cancelAuto(e),
              child: const Text('Cancelar envío'),
            ),
        ],
      ),
    );
  }

  Widget _blockedCard(InboxItem i) {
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

  Widget _card(PendingEntry e) {
    final i = e.item;
    final sel = _sel[e.id] ??= {};
    final chosen = [
      for (final g in _groups)
        if (sel.contains(g.id)) g,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      i.fileLabel.isEmpty ? 'Texto' : i.fileLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pickGroups(e),
                  icon: const Icon(Icons.arrow_drop_down),
                  label: const Text('Elegir grupo'),
                ),
              ],
            ),
            if (i.text.isNotEmpty) Text(i.text),
            if (e.autoState.isNotEmpty) _autoInfo(e),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Ver lectura', style: TextStyle(fontSize: 12)),
              children: [
                Builder(
                  builder: (_) {
                    final pr = proposeFor('${e.item.text} ${e.ocrText}', _groups);
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        'Tipo: ${pr.kind.name}\n'
                        'Seguro: ${pr.safe}\n'
                        'Nota: ${pr.note}\n'
                        'Grupos (${pr.groups.length}): ${pr.groups.take(8).map((g) => g.name).join(", ")}\n'
                        'Leido: ${e.ocrText}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                ),
              ],
            ),
            if (i.fileLabel.isNotEmpty)
              TextButton.icon(
                onPressed: _busy ? null : () => _openFile(e),
                icon: const Icon(Icons.visibility),
                label: const Text('Ver archivo'),
              ),
            const SizedBox(height: 4),
            Text(_left(e.createdAt), style: const TextStyle(fontSize: 12)),
            if (e.sentTo.isNotEmpty)
              Text(
                'Ya enviado a ${e.sentTo.length} grupos. Solo se reenvía a los que faltan.',
                style: const TextStyle(fontSize: 12),
              ),
            const SizedBox(height: 8),
            if (!_shown.contains(e.id))
              Row(
                children: [
                  Text(
                    sel.isEmpty
                        ? 'Sin propuesta'
                        : '${sel.length} grupos seleccionados',
                    style: const TextStyle(fontSize: 12),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _shown.add(e.id)),
                    child: const Text('Mostrar grupos'),
                  ),
                ],
              )
            else if (chosen.isEmpty)
              const Text(
                'Sin propuesta. Usa "Elegir grupo" para escoger destino.',
                style: TextStyle(fontSize: 12),
              )
            else if (chosen.length > 12)
              Row(
                children: [
                  Text(
                    'Aviso general: ${chosen.length} canales',
                    style: const TextStyle(fontSize: 12),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => setState(() => sel.clear()),
                    child: const Text('Quitar todos'),
                  ),
                ],
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final g in chosen)
                    InputChip(
                      label: Text(
                        g.telegramChatId.isEmpty
                            ? '${g.name} (sin canal)'
                            : g.name,
                      ),
                      onDeleted: _busy
                          ? null
                          : () => setState(() => sel.remove(g.id)),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _busy || sel.isEmpty || e.autoBusy ? null : () => _send(e),
                  child: Text('Enviar (${sel.length})'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _busy ? null : () => _discard(e),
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
    final empty = _entries.isEmpty && _blocked.isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pendientes'),
        actions: [
          IconButton(
            tooltip: 'Añadir carteles',
            icon: const Icon(Icons.add_photo_alternate),
            onPressed: _loading || _busy ? null : _addPosters,
          ),
          IconButton(
            tooltip: _cleaning ? 'Salir de limpiar' : 'Limpiar',
            icon: Icon(_cleaning ? Icons.close : Icons.cleaning_services),
            onPressed: _loading || _busy
                ? null
                : () => setState(() {
                    _cleaning = !_cleaning;
                    _marked.clear();
                  }),
          ),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : empty
          ? const Center(child: Text('No hay mensajes pendientes.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${_entries.length} de $pendingMax pendientes · '
                  'caducan a los $pendingDays días',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_waiting > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Lleno: $_waiting mensajes esperan en Telegram '
                      '(se pierden a las 24 h). Envía o descarta alguno.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                if (AutoSender.lastError.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Envío automático: ${AutoSender.lastError}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                for (final i in _blocked) _blockedCard(i),
                if (_cleaning)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(
                                () => _marked
                                  ..clear()
                                  ..addAll(_entries.map((e) => e.id)),
                              ),
                        child: const Text('Seleccionar todo'),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(_marked.clear),
                        child: const Text('Ninguno'),
                      ),
                      ElevatedButton(
                        onPressed: _busy || _marked.isEmpty
                            ? null
                            : _deleteMarked,
                        child: Text('Borrar (${_marked.length})'),
                      ),
                    ],
                  ),
                for (final e in _entries)
                  if (_cleaning)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _marked.contains(e.id),
                          onChanged: _busy
                              ? null
                              : (on) => setState(() {
                                  if (on == true) {
                                    _marked.add(e.id);
                                  } else {
                                    _marked.remove(e.id);
                                  }
                                }),
                        ),
                        Expanded(child: _card(e)),
                      ],
                    )
                  else
                    _card(e),
              ],
            ),
    );
  }
}