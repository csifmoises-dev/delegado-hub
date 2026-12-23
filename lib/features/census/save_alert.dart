// lib/features/census/save_alert.dart
import 'package:material_ui/material_ui.dart';

import 'census_form_page.dart';
import 'save_queue.dart';

final appNavigatorKey = GlobalKey<NavigatorState>();

void mostrarFalloGuardado(SaveJob job, Object error) {
  final context = appNavigatorKey.currentState?.overlay?.context;
  if (context == null) return;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => AlertDialog(
      title: const Text('No se ha guardado'),
      content: Text('${job.person.name}\n\n$error'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Descartar'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(dialog);
            appNavigatorKey.currentState?.push(
              MaterialPageRoute<void>(
                builder: (_) => CensusFormPage(
                  person: job.person,
                  source: job.source,
                  borrador: job.changes,
                ),
              ),
            );
          },
          child: const Text('Ir a la ficha'),
        ),
      ],
    ),
  );
}