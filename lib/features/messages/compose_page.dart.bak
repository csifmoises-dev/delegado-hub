// lib/features/messages/compose_page.dart
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../channels/channel_sender.dart';
import '../channels/telegram_sender.dart';
import '../channels/whatsapp_share_sender.dart';
import '../groups/group_model.dart';
import '../groups/group_sections.dart';
import '../groups/groups_repository.dart';
import '../inbox/group_proposer.dart';
import '../inbox/ocr_reader.dart';
import '../settings/bot_token_store.dart';
import 'history_repository.dart';

const _maxFiles = 10;

String _size(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / 1024).ceil()} KB';
}

class ComposePage extends StatefulWidget {
  const ComposePage({super.key, required this.author});

  final String author;

  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  final _repo = GroupsRepository();
  final _text = TextEditingController();
  final Set<String> _selected = {};
  final List<Attachment> _files = [];
  final List<String> _notes = [];
  bool _sending = false;
  String? _report;
  List<Group> _groups = [];
  String _proposalNote = '';
  bool _reading = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pick() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (picked.isEmpty) return; // canceló
      var skipped = false;
      for (final f in picked) {
        if (_files.length >= _maxFiles) {
          skipped = true;
          break;
        }
        final bytes = await f.readAsBytes();
        _files.add(Attachment(name: f.name, bytes: bytes));
        _notes.add('');
      }
      if (!mounted) return;
      setState(() {});
      if (skipped) _toast('Máximo $_maxFiles archivos.');
      await _propose();
    } catch (_) {
      _toast('No se pudo leer el archivo.');
    }
  }

  String _describe(Proposal p, List<Group> withChannel) {
    if (p.safe && withChannel.isNotEmpty) {
      if (p.kind == ProposalKind.general) {
        return 'Aviso general: ${withChannel.length} canales.';
      }
      if (withChannel.length > 12) {
        return 'Propuesta${p.note.isEmpty ? "" : " (${p.note})"}: ${withChannel.length} grupos.';
      }
      return 'Propuesta: ${withChannel.map((g) => g.name).join(", ")}${p.note.isEmpty ? "" : ". ${p.note}"}';
    }
    return p.note.isEmpty
        ? 'Sin propuesta: elige los grupos a mano.'
        : '${p.note}. Elige los grupos a mano.';
  }

  List<Group> _withChannel(Proposal p) => [
    for (final g in p.groups)
      if (g.telegramChatId.isNotEmpty) g,
  ];

  /// Lee cada imagen por separado; los grupos marcados son la suma de todas.
  Future<void> _propose() async {
    if (_groups.isEmpty) return;
    setState(() {
      _reading = true;
      _proposalNote = '';
    });
    final picked = <String>{};
    final notes = List<String>.filled(_files.length, '');
    var anyImage = false;
    var textNote = '';
    for (var i = 0; i < _files.length; i++) {
      final f = _files[i];
      if (!f.isImage) {
        notes[i] = 'PDF: no se lee. Elige los grupos a mano.';
        continue;
      }
      anyImage = true;
      final ocr = await readImageBytes(f.bytes);
      final p = proposeFor('${_text.text} $ocr', _groups);
      final wc = _withChannel(p);
      notes[i] = _describe(p, wc);
      if (p.safe && wc.isNotEmpty) {
        picked.addAll(wc.map((g) => g.id));
      } else if (ocr.trim().isEmpty) {
        notes[i] +=
            ' [OCR vacio${lastOcrError.isEmpty ? "" : "; error: $lastOcrError"}]';
      } else {
        final flat = ocr.replaceAll(RegExp(r'\s+'), ' ').trim();
        notes[i] +=
            ' [Leido: ${flat.length > 400 ? flat.substring(0, 400) : flat}]';
      }
    }
    if (!anyImage) {
      final p = proposeFor(_text.text, _groups);
      final wc = _withChannel(p);
      textNote = _describe(p, wc);
      if (p.safe && wc.isNotEmpty) picked.addAll(wc.map((g) => g.id));
    }
    if (!mounted) return;
    if (notes.length != _files.length) {
      setState(() => _reading = false);
      return;
    }
    setState(() {
      _reading = false;
      _notes
        ..clear()
        ..addAll(notes);
      if (picked.isNotEmpty) {
        _selected
          ..clear()
          ..addAll(picked);
      }
      _proposalNote = anyImage
          ? (picked.isEmpty
                ? ''
                : 'Total: ${picked.length} grupos marcados (suma de todos los carteles). Revisa antes de enviar.')
          : textNote;
    });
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

  Future<void> _whatsapp() async {
    final r = await WhatsappShareSender().send(
      OutgoingMessage(text: _text.text),
      '',
    );
    if (!r.ok) _toast(r.error ?? 'Error');
  }

  Future<void> _send(List<Group> groups) async {
    final targets = groups.where((g) => _selected.contains(g.id)).toList();
    if (targets.length > 12) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('¿Enviar a estos grupos?'),
          content: Text('Aviso general a ${targets.length} canales.'),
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
    }
    setState(() {
      _sending = true;
      _report = null;
    });
    String token = '';
    try {
      token = await BotTokenStore().read();
    } catch (_) {}
    final sender = TelegramSender(token);
    final lines = <String>[];
    final results = <String, bool>{};
    for (final g in targets) {
      final r = await sender.send(
        OutgoingMessage(text: _text.text, attachments: List.of(_files)),
        g.telegramChatId,
      );
      results[g.name] = r.ok;
      lines.add('${r.ok ? "✔" : "✘"} ${g.name}${r.ok ? "" : ": ${r.error}"}');
    }
    try {
      final label = _files.isEmpty
          ? ''
          : '[Adjuntos: ${_files.map((f) => f.name).join(", ")}] ';
      await HistoryRepository().add(
        text: '$label${_text.text.trim()}',
        author: widget.author,
        results: _collapse(results),
      );
    } catch (_) {
      lines.add('(No se pudo guardar en el historial)');
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _report = lines.join('\n');
    });
  }

  /// Muestra el adjunto grande, con zoom, y la nota de la propuesta debajo.
  void _preview(Attachment f) {
    final idx = _files.indexOf(f);
    final note = idx >= 0 ? _notes[idx] : '';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(f.name)),
          body: InteractiveViewer(
            maxScale: 6,
            child: Center(child: Image.memory(f.bytes)),
          ),
          bottomNavigationBar: note.isEmpty
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(note),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _fileTile(int i) {
    final f = _files[i];
    return Card(
      child: ListTile(
        dense: true,
        onTap: f.isImage ? () => _preview(f) : null,
        leading: f.isImage
            ? SizedBox(
                width: 48,
                height: 48,
                child: Image.memory(
                  f.bytes,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.image),
                ),
              )
            : const Icon(Icons.picture_as_pdf, size: 32),
        title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(_size(f.bytes.length)),
        trailing: IconButton(
          tooltip: 'Quitar adjunto',
          icon: const Icon(Icons.close),
          onPressed: () => setState(() {
            _files.removeAt(i);
            _notes.removeAt(i);
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final len = _text.text.trim().length;
    return Scaffold(
      appBar: AppBar(title: const Text('Redactar')),
      body: StreamBuilder<List<Group>>(
        stream: _repo.watchAll(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text('No se pudieron cargar los grupos.'),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final groups = snap.data!;
          _groups = groups;
          final canSend =
              !_sending &&
              (len > 0 || _files.isNotEmpty) &&
              len <= telegramMaxText &&
              _selected.isNotEmpty;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _text,
                minLines: 5,
                maxLines: 12,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Mensaje',
                  helperText: _files.isEmpty
                      ? '$len / $telegramMaxText'
                      : '$len / $telegramMaxText (pie de archivo hasta $telegramMaxCaption)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _files.length >= _maxFiles ? null : _pick,
                  icon: const Icon(Icons.attach_file),
                  label: Text('Adjuntar (${_files.length}/$_maxFiles)'),
                ),
              ),
              for (var i = 0; i < _files.length; i++) ...[
                _fileTile(i),
                if (_notes[i].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 8),
                    child: Text(
                      _notes[i],
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _reading || _sending ? null : _propose,
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(_reading ? 'Leyendo cartel...' : 'Proponer grupos'),
                ),
              ),
              if (_proposalNote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _proposalNote,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'Enviar a:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final e in <MapEntry<String, List<Group>>>[
                MapEntry(todasLasCategorias, groups),
                ...groupBySection(groups).entries,
              ])
                ExpansionTile(
                  key: ValueKey('sec-${e.key}'),
                  initiallyExpanded: false,
                  title: Text(
                    e.key,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${e.value.length} grupos · '
                    '${e.value.where((g) => _selected.contains(g.id)).length} seleccionados',
                  ),
                  children: [
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => setState(() {
                            for (final g in e.value) {
                              if (g.telegramChatId.isNotEmpty) {
                                _selected.add(g.id);
                              }
                            }
                          }),
                          child: const Text('Marcar todos'),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            for (final g in e.value) {
                              _selected.remove(g.id);
                            }
                          }),
                          child: const Text('Quitar todos'),
                        ),
                      ],
                    ),
                    for (final g in e.value)
                      CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _selected.contains(g.id),
                        title: Text(g.name),
                        subtitle: g.telegramChatId.isEmpty
                            ? const Text('Sin canal')
                            : null,
                        onChanged: g.telegramChatId.isEmpty
                            ? null
                            : (on) => setState(() {
                                if (on == true) {
                                  _selected.add(g.id);
                                } else {
                                  _selected.remove(g.id);
                                }
                              }),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: canSend ? () => _send(groups) : null,
                    icon: const Icon(Icons.send),
                    label: Text('Enviar a ${_selected.length} grupo(s)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: len > 0 ? _whatsapp : null,
                    icon: const Icon(Icons.chat),
                    label: const Text('Abrir en WhatsApp'),
                  ),
                ],
              ),
              if (_report != null) ...[
                const SizedBox(height: 16),
                SelectableText(_report!),
              ],
            ],
          );
        },
      ),
    );
  }
}

