// lib/features/messages/history_page.dart
import 'package:material_ui/material_ui.dart';

import 'history_repository.dart';
import 'telegram_image.dart';

String _fmt(DateTime? d) {
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class HistoryPage extends StatelessWidget {
  HistoryPage({super.key});

  final _repo = HistoryRepository();

  Widget _destinations(HistoryEntry e) {
    final n = e.sentTo.length;
    final f = e.failedTo.length;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      title: Text(
        'Enviado a $n ${n == 1 ? "grupo" : "grupos"}'
        '${f == 0 ? "" : " · $f fallidos"}',
        style: const TextStyle(fontSize: 13),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SelectableText(
            [
              for (final g in e.sentTo) '✔ $g',
              for (final g in e.failedTo) '✘ $g',
            ].join('\n'),
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _card(HistoryEntry e) {
    final legacy = e.sentTo.isEmpty && e.failedTo.isEmpty;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_fmt(e.sentAt)} · ${e.author}',
              style: const TextStyle(fontSize: 12),
            ),
            if (e.text.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  e.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (e.files.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in e.files) TelegramThumb(file: f, size: 80),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            if (legacy)
              Text(
                e.results.entries
                    .map((r) => '${r.value ? "✔" : "✘"} ${r.key}')
                    .join('  '),
                style: const TextStyle(fontSize: 12),
              )
            else
              _destinations(e),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: StreamBuilder<List<HistoryEntry>>(
        stream: _repo.watchRecent(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('No se pudo cargar el historial.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const Center(child: Text('Todavía no hay envíos.'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => _card(items[i]),
          );
        },
      ),
    );
  }
}