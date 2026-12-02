// lib/features/census/census_page.dart
import 'package:flutter/material.dart';
import 'census_sheet_reader.dart';
import 'sheets_auth.dart';

class CensusPage extends StatefulWidget {
  const CensusPage({super.key});

  @override
  State<CensusPage> createState() => _CensusPageState();
}

class _CensusPageState extends State<CensusPage> {
  List<Map<String, String>> _rows = [];
  bool _loading = false;
  String? _error;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = await signInToGoogle();
      final rows = await readCensusRows(client);
      client.close();
      setState(() => _rows = rows);
    } catch (e) {
      await signOutGoogle();
      setState(() => _error =
          'No se pudo cargar. Pulsa de nuevo para iniciar sesión.\n$e');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await signOutGoogle();
    setState(() => _rows = []);
  }

  @override
  Widget build(BuildContext context) {
    final active =
        _rows.where((r) => (r['ESTADO'] ?? '').toUpperCase() != 'BAJA').toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Censo'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión de Google',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton.icon(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.cloud_download),
              label: const Text('Cargar censo'),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_rows.isNotEmpty) ...[
              Text('${active.length} personas activas',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: active.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(active[i]['NOMBRE COMPLETO'] ?? ''),
                    subtitle: Text(
                        '${active[i]['CATEGORÍA'] ?? ''} · ${active[i]['CENTRO TRABAJO'] ?? ''}'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}