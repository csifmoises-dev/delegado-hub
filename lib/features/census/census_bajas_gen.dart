// lib/features/census/census_bajas_gen.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'census_form_widgets.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_proxy.dart';
import 'census_reader.dart';
import 'census_search.dart';
import 'census_source.dart';

/// Pestaña BAJAS del Provincial (No activos). Solo lectura y recuperar.
final bajasGenProvider = FutureProvider<List<CensusPerson>>((ref) async {
  final rows = await fetchBajasGenRowsProxy(censusSources.last.sheetId);
  if (rows.isEmpty) return [];
  final h = rows.indexWhere((r) => r.any((c) => foldText('$c') == 'dni'));
  if (h < 0) return [];
  return censusFromRows(rows);
});

class CensusBajaGenPage extends ConsumerStatefulWidget {
  const CensusBajaGenPage({super.key, required this.person});

  final CensusPerson person;

  @override
  ConsumerState<CensusBajaGenPage> createState() => _CensusBajaGenPageState();
}

class _CensusBajaGenPageState extends ConsumerState<CensusBajaGenPage> {
  bool _busy = false;
  String? _error;

  Future<void> _recover() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recuperar'),
        content: Text(
          '¿Devolver a ${widget.person.name} a Activos del Provincial?\n\n'
          'No se toca AGS Sur, contactos ni agenda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Recuperar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    final gen = censusSources.last;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final avisos = await recuperarBajaGenProxy(
        gen.sheetId,
        widget.person.dni,
        widget.person.phone,
        widget.person.name,
      );
      ref.invalidate(bajasGenProvider);
      ref.read(censusProviderFor(gen).notifier).loadFromGoogle();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Resultado'),
          content: SingleChildScrollView(child: Text(avisos.join('\n\n'))),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      nav.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No se pudo recuperar: $e';
      });
    }
  }

  Widget _row(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text('$label: $value'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = widget.person;
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CensusSection(
                title: 'No activo del Provincial (solo lectura)',
                children: [
                  _row('DNI', p.dni),
                  _row('Teléfono', p.phone),
                  _row('Correo', p.email),
                  _row('Categoría', p.get(CensusKeys.category)),
                  _row('Vinculación', p.get(CensusKeys.link)),
                  _row('Centro', p.get(CensusKeys.center)),
                  _row('Fecha de baja', p.get(CensusKeys.bajaDate)),
                  _row('Motivo', p.get(CensusKeys.bajaReason)),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: cs.error)),
                ),
              FilledButton.icon(
                onPressed: _busy ? null : _recover,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore),
                label: const Text('Recuperar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}