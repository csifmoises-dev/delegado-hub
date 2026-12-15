// lib/features/messages/history_page.dart
import 'package:material_ui/material_ui.dart';

import 'history_repository.dart';

String _fmt(DateTime? d) {
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class HistoryPage extends StatelessWidget {
  HistoryPage({super.key});

  final _repo = HistoryRepository();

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
          return ListView(
            children: [
              for (final e in items)
                ListTile(
                  title: Text(
                    e.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${_fmt(e.sentAt)} · ${e.author}\n'
                    '${e.results.entries.map((r) => "${r.value ? "✔" : "✘"} ${r.key}").join("  ")}',
                  ),
                  isThreeLine: true,
                ),
            ],
          );
        },
      ),
    );
  }
}
