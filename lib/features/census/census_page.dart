import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_form_page.dart';
import 'census_providers.dart';
import 'census_search.dart';
import 'census_source.dart';
import 'census_tile.dart';

class CensusPage extends ConsumerStatefulWidget {
  const CensusPage({super.key, required this.source});

  final CensusSource source;

  @override
  ConsumerState<CensusPage> createState() => _CensusPageState();
}

class _CensusPageState extends ConsumerState<CensusPage> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(censusProviderFor(widget.source).notifier).autoLoad(),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = censusProviderFor(widget.source);
    final s = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final results = searchCensus(s.people, _query);
    final loaded = s.people.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.source.title),
        actions: [
          IconButton(
            tooltip: 'Recargar desde Drive',
            icon: const Icon(Icons.refresh),
            onPressed: notifier.loadFromGoogle,
          ),
          IconButton(
            tooltip: 'Cargar desde archivo',
            icon: const Icon(Icons.upload_file),
            onPressed: notifier.pickAndLoad,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: s.loading
                ? const CircularProgressIndicator()
                : loaded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _ctrl,
                            autofocus: true,
                            onChanged: (v) => setState(() => _query = v),
                            decoration: InputDecoration(
                              hintText: 'Buscar por nombre, apellidos o DNI',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _query.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed: () {
                                        _ctrl.clear();
                                        setState(() => _query = '');
                                      },
                                    ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide(color: cs.primary),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _query.isEmpty
                                ? '${s.people.length} afiliados · ${s.fileName}'
                                : '${results.length} resultado(s)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: ListView(
                              children: [
                                for (final p in results)
                                  CensusTile(
                                    person: p,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CensusFormPage(
                                          person: p,
                                          source: widget.source,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.groups, size: 72, color: cs.primary),
                          const SizedBox(height: 12),
                          const Text('Carga el censo desde Google Drive'),
                          if (s.error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: cs.error),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: notifier.loadFromGoogle,
                            icon: const Icon(Icons.cloud_download),
                            label: const Text('Cargar desde Drive'),
                          ),
                          TextButton(
                            onPressed: notifier.pickAndLoad,
                            child: const Text('O cargar desde archivo'),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}
