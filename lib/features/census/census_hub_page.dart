// lib/features/census/census_hub_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'censo_sync_page.dart';
import 'census_bajas_gen.dart';
import 'census_desaf.dart';
import 'census_desaf_detail_page.dart';
import 'census_desaf_page.dart';
import 'census_filters.dart';
import 'census_form_page.dart';
import 'census_jubilados_page.dart';
import 'census_page.dart';
import 'census_person.dart';
import 'census_providers.dart';
import 'census_source.dart';
import 'census_tile.dart';
import 'plantilla_page.dart';
import 'plantilla_sync_page.dart';
import 'traslados_page.dart';

const _minChars = 3;
const _maxPerPart = 25;

class CensusHubPage extends ConsumerStatefulWidget {
  const CensusHubPage({super.key});

  @override
  ConsumerState<CensusHubPage> createState() => _CensusHubPageState();
}

class _CensusHubPageState extends ConsumerState<CensusHubPage> {
  final _ctrl = TextEditingController();
  String _query = '';
  bool _started = false;

  CensusSource get _ags => censusSources.first;
  CensusSource get _gen => censusSources.last;

  bool get _searching => _query.trim().length >= _minChars;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    final first = !_started && v.trim().length >= _minChars;
    setState(() {
      _query = v;
      if (first) _started = true;
    });
    if (first) {
      for (final s in censusSources) {
        Future.microtask(
          () => ref.read(censusProviderFor(s).notifier).autoLoad(),
        );
      }
    }
  }

  void _open(CensusPerson p, CensusSource s) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CensusFormPage(person: p, source: s),
      ),
    );
  }

  void _openDesaf(CensusPerson p) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CensusDesafDetailPage(person: p)),
    );
  }

  List<Widget> _section(
    BuildContext context,
    String title,
    List<CensusPerson> all,
    void Function(CensusPerson) onTap,
  ) {
    final cs = Theme.of(context).colorScheme;
    final found = applyFilters(all, _query, {});
    if (found.isEmpty) return [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6, left: 4),
        child: Text(
          found.length > _maxPerPart
              ? '$title · ${found.length} (se muestran $_maxPerPart)'
              : '$title · ${found.length}',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
        ),
      ),
      for (final p in found.take(_maxPerPart))
        CensusTile(person: p, onTap: () => onTap(p)),
    ];
  }

  void _openBajaGen(CensusPerson p) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CensusBajaGenPage(person: p)),
    );
  }

  List<Widget> _plantillaSection(
    BuildContext context,
    List<PlantillaItem> items,
  ) {
    if (items.isEmpty) return [];
    final cs = Theme.of(context).colorScheme;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6, left: 4),
        child: Text(
          items.length > _maxPerPart
              ? 'Plantilla · No afiliados · ${items.length} (se muestran $_maxPerPart)'
              : 'Plantilla · No afiliados · ${items.length}',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
        ),
      ),
      for (final it in items.take(_maxPerPart)) PlantillaTile(item: it),
    ];
  }

  Widget _results(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sa = ref.watch(censusProviderFor(_ags));
    final sg = ref.watch(censusProviderFor(_gen));
    final sd = ref.watch(desafiliadosProvider);
    final sb = ref.watch(bajasGenProvider);
    final sp = ref.watch(plantillaProvider);
    final loading =
        sa.loading || sg.loading || sd.isLoading || sb.isLoading || sp.isLoading;
    final bajasGen = sb.value ?? const <CensusPerson>[];
    final plant = [
      for (final it in sp.value?.items ?? const <PlantillaItem>[])
        if (!it.afiliado && plantillaMatches(it, _query)) it,
    ];
    final desaf = sd.value ?? const <CensusPerson>[];

    final children = <Widget>[
      ..._section(
        context,
        'AGS Sur',
        [for (final p in sa.people) if (!esJubilado(p)) p],
        (p) => _open(p, _ags),
      ),
      ..._section(
        context,
        'Provincial',
        [for (final p in sg.people) if (!esJubilado(p)) p],
        (p) => _open(p, _gen),
      ),
      ..._section(context, 'Provincial · No activos', bajasGen, _openBajaGen),
      ..._section(
        context,
        'Jubilados · AGS Sur',
        [for (final p in sa.people) if (esJubilado(p)) p],
        (p) => _open(p, _ags),
      ),
      ..._section(
        context,
        'Jubilados · Provincia',
        [for (final p in sg.people) if (esJubilado(p)) p],
        (p) => _open(p, _gen),
      ),
      ..._section(
        context,
        'Desafiliados',
        desaf.where((p) => !esOtraProvincia(p)).toList(),
        _openDesaf,
      ),
      ..._section(
        context,
        'Afiliados otra provincia',
        desaf.where(esOtraProvincia).toList(),
        _openDesaf,
      ),
    ];
    final errors = [
      if (sa.error != null) 'AGS Sur: ${sa.error}',
      if (sg.error != null) 'Provincial: ${sg.error}',
      if (sd.hasError) 'No afiliados: ${sd.error}',
      if (sb.hasError) 'Provincial No activos: ${sb.error}',
      if (sp.hasError) 'Plantilla: ${sp.error}',
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (loading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
        for (final e in errors)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(e, style: TextStyle(color: cs.error)),
          ),
        if (sp.hasError)
          TextButton(
            onPressed: () => ref.invalidate(plantillaProvider),
            child: const Text('Reintentar plantilla'),
          ),
        ...children,
        ..._plantillaSection(context, plant),
        if (!loading && children.isEmpty && plant.isEmpty && errors.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Sin resultados')),
          ),
      ],
    );
  }

  Widget _buttons(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(top: 12),
      children: [
        for (final s in censusSources) ...[
          _HubButton(
            title: s.title,
            subtitle: s.subtitle,
            icon: s.icon,
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => CensusPage(source: s))),
          ),
          const SizedBox(height: 16),
        ],
        _HubButton(
          title: 'PLANTILLA AGS SUR DE SEVILLA',
          subtitle: 'Plantilla del área: afiliados en verde, no afiliados en gris',
          icon: Icons.groups,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PlantillaPage()),
          ),
        ),
        const SizedBox(height: 16),
        _HubButton(
          title: 'NO AFILIADOS SEVILLA',
          subtitle: 'Desafiliados y afiliados de otra provincia (solo lectura)',
          icon: Icons.person_off,
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CensusDesafPage())),
        ),
        const SizedBox(height: 16),
        _HubButton(
          title: 'JUBILADOS',
          subtitle: 'AGS Sur de Sevilla y Provincia de Sevilla',
          icon: Icons.elderly,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CensusJubiladosPage()),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Censo'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sincronizar',
            onSelected: (v) {
              if (v == 'censo') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CensoSyncPage()),
                );
              } else if (v == 'plantilla') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PlantillaSyncPage()),
                );
              } else if (v == 'opes') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const TrasladosPage(ope: true),
                  ),
                );
              } else if (v == 'traslados') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TrasladosPage()),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'censo', child: Text('Censo')),
              PopupMenuItem(value: 'plantilla', child: Text('Plantilla')),
              PopupMenuItem(value: 'traslados', child: Text('Traslados')),
              PopupMenuItem(
                value: 'opes',
                child: Text('OPEs'),
              ),
              PopupMenuItem(
                value: 'acoplamientos',
                enabled: false,
                child: Text('Acoplamientos (próximamente)'),
              ),
              PopupMenuItem(
                value: 'otros',
                enabled: false,
                child: Text('Otros movimientos (próximamente)'),
              ),
            ],
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sync, size: 20),
                  SizedBox(width: 4),
                  Text('Sincronizar'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _ctrl,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText:
                        'Buscar en todos los listados (nombre, DNI o teléfono)',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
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
                if (_query.isNotEmpty && !_searching)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 8),
                    child: Text(
                      'Escribe al menos $_minChars letras',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                Expanded(
                  child: _searching ? _results(context) : _buttons(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HubButton extends StatelessWidget {
  const _HubButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.primary.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                child: Icon(icon, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}
