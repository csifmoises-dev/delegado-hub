import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'category_section.dart';
import 'category_stats.dart';
import 'contact_model.dart';
import 'contact_parser.dart';

class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  List<Contact>? _contacts;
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
        _contacts = parseContacts(text);
        _error = null;
      });
    } catch (_) {
      setState(() => _error = 'Error al leer el CSV.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _contacts;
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
                '${contacts.length} contactos leídos',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    CategorySection(
                      title: 'Etiquetas',
                      counts: countValues(contacts.expand((c) => c.labels)),
                    ),
                    CategorySection(
                      title: 'Centros',
                      counts: countValues(contacts.map((c) => c.center)),
                    ),
                    CategorySection(
                      title: 'Puestos',
                      counts: countValues(contacts.map((c) => c.position)),
                    ),
                    CategorySection(
                      title: 'Contrato / Situación',
                      counts: countValues(contacts.map((c) => c.contract)),
                    ),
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
