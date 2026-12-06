// lib/features/contacts/import_page.dart
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'category_section.dart';
import 'category_stats.dart';
import 'contact_cleaner.dart';
import 'contact_model.dart';
import 'contact_parser.dart';
import 'mappings_repository.dart';
import 'name_mappings.dart';
import 'options_repository.dart';
import 'variants_section.dart';

class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _repo = MappingsRepository();
  final _optionsRepo = OptionsRepository();
  List<Contact>? _raw;
  NameMappings _maps = NameMappings();
  bool _dirty = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _load() async {
    try {
      final m = await _repo.load();
      if (mounted) setState(() => _maps = m);
    } catch (_) {
      _toast('No se pudieron cargar las unificaciones guardadas.');
    }
  }

  Future<void> _save() async {
    try {
      await _repo.save(_maps);
      if (mounted) setState(() => _dirty = false);
      _toast('Unificaciones guardadas');
    } catch (_) {
      _toast('No se pudo guardar. Revisa la conexión.');
    }
  }

  List<String> _sorted(Iterable<String?> values) {
    final set = values.whereType<String>().where((v) => v.isNotEmpty).toSet();
    return set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Future<void> _saveOptions(List<Contact> contacts) async {
    try {
      await _optionsRepo.save({
        catLabels: _sorted(contacts.expand((c) => c.labels)),
        catCenter: _sorted(contacts.map((c) => c.center)),
        catPosition: _sorted(contacts.map((c) => c.position)),
        catContract: _sorted(contacts.map((c) => c.contract)),
      });
      _toast('Opciones para grupos guardadas');
    } catch (_) {
      _toast('No se pudieron guardar las opciones.');
    }
  }

  Future<void> _pick() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      setState(() {
        _raw = parseContacts(text);
        _error = null;
      });
    } catch (_) {
      setState(() => _error = 'Error al leer el CSV.');
    }
  }

  List<Widget> _category(String title, String key, Map<String, int> counts) {
    void merge(List<String> values, String name) {
      setState(() {
        _maps.add(key, values, name);
        _dirty = true;
      });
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Elegir CSV'),
                ),
                if (_dirty)
                  OutlinedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: const Text('Guardar unificaciones'),
                  ),
                if (contacts != null)
                  OutlinedButton.icon(
                    onPressed: () => _saveOptions(contacts),
                    icon: const Icon(Icons.checklist),
                    label: const Text('Guardar opciones para grupos'),
                  ),
              ],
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
                    ..._category(
                      'Etiquetas',
                      catLabels,
                      countValues(contacts.expand((c) => c.labels)),
                    ),
                    ..._category(
                      'Centros',
                      catCenter,
                      countValues(contacts.map((c) => c.center)),
                    ),
                    ..._category(
                      'Puestos',
                      catPosition,
                      countValues(contacts.map((c) => c.position)),
                    ),
                    ..._category(
                      'Contrato / Situación',
                      catContract,
                      countValues(contacts.map((c) => c.contract)),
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
