import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'category_section.dart';
import 'category_stats.dart';
import 'contact_cleaner.dart';
import 'contact_model.dart';
import 'contact_parser.dart';
import 'name_mappings.dart';
import 'variants_section.dart';

class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  List<Contact>? _raw;
  NameMappings _maps = NameMappings();
  String? _error;

  Future<void> _pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );
      if (result == null) return;
      final bytes = result.files.single.bytes;
      if (bytes == null) {
        setState(() => _error = 'No se pudo leer el archivo.');
        return;
      }
      final text = utf8.decode(bytes, allowMalformed: true);
      setState(() {
        _raw = parseContacts(text);
        _maps = NameMappings();
        _error = null;
      });
    } catch (_) {
      setState(() => _error = 'Error al leer el CSV.');
    }
  }

  List<Widget> _category(String title, String key, Map<String, int> counts) {
    void merge(List<String> values, String name) {
      setState(() => _maps.add(key, values, name));
    }

    return [
      CategorySection(title: title, counts: counts, onMerge: merge),
      VariantsSection(title: title, counts: counts, onMerge: merge),
      const SizedBox(height: 8),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final raw = _raw;
    final contacts = raw == null ? null : applyMappings(raw, _maps);
    return Scaffold(
      appBar: AppBar(title: const Text('Importar contactos')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'El archivo se lee solo en este equipo. No se sube nada.',
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _pick,
              icon: const Icon(Icons.upload_file),
              label: const Text('Elegir CSV'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            if (contacts != null) ...[
              const SizedBox(height: 16),
              Text(
                '${contacts.length} contactos leídos · '
                '${_maps.total} nombres unificados',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    ..._category('Etiquetas', catLabels,
                        countValues(contacts.expand((c) => c.labels))),
                    ..._category('Centros', catCenter,
                        countValues(contacts.map((c) => c.center))),
                    ..._category('Puestos', catPosition,
                        countValues(contacts.map((c) => c.position))),
                    ..._category('Contrato / Situación', catContract,
                        countValues(contacts.map((c) => c.contract))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
