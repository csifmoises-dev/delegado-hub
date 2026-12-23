import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_google.dart';
import 'census_person.dart';
import 'census_proxy.dart';
import 'census_reader.dart';
import 'census_source.dart';
import 'save_queue.dart';

class CensusState {
  const CensusState({
    this.people = const [],
    this.fileName,
    this.error,
    this.loading = false,
    this.fromGoogle = false,
  });

  final List<CensusPerson> people;
  final String? fileName;
  final String? error;
  final bool loading;
  final bool fromGoogle;
}

class CensusNotifier extends Notifier<CensusState> {
  CensusNotifier(this.source);

  final CensusSource source;

  @override
  CensusState build() {
    SaveQueue.instance.addFailListener(_deshacer);
    ref.onDispose(() => SaveQueue.instance.removeFailListener(_deshacer));
    return const CensusState();
  }

  void _ponerPersonas(List<CensusPerson> people) {
    state = CensusState(
      people: people,
      fileName: state.fileName,
      fromGoogle: true,
    );
  }

  /// Cambia la lista al momento y guarda en segundo plano.
  void guardarEnCola(CensusPerson p, Map<String, String> changes) {
    SaveQueue.instance.add(SaveJob(source, p, changes));
    _ponerPersonas([
      for (final x in state.people)
        x.row == p.row
            ? CensusPerson(row: x.row, values: {...x.values, ...changes})
            : x,
    ]);
  }

  void _deshacer(SaveJob job) {
    if (job.source.sheetId != source.sheetId || !state.fromGoogle) return;
    final antes = {
      for (final k in job.changes.keys) k: job.person.values[k] ?? '',
    };
    final people = [
      for (final x in state.people)
        job.isSame(x)
            ? CensusPerson(row: x.row, values: {...x.values, ...antes})
            : x,
    ];
    _ponerPersonas(
      SaveQueue.instance.apply(source.sheetId, people, SaveQueue.instance.mark),
    );
  }

  Future<void> _run(
    String name,
    Future<List<CensusPerson>> Function() job, {
    bool fromGoogle = false,
  }) async {
    state = const CensusState(loading: true);
    try {
      final mark = SaveQueue.instance.mark;
      final loaded = await job();
      state = CensusState(
        people: fromGoogle
            ? SaveQueue.instance.apply(source.sheetId, loaded, mark)
            : loaded,
        fileName: name,
        fromGoogle: fromGoogle,
      );
    } catch (e) {
      state = CensusState(error: 'No se pudo cargar el censo: $e');
    }
  }

  Future<void> loadFromGoogle() => _run(
    'Google Drive',
    () async => censusFromRows(await fetchCensusRows(source.sheetId)),
    fromGoogle: true,
  );

  Future<void> autoLoad() async {
    if (state.people.isNotEmpty || state.loading) return;
    await loadFromGoogle();
  }

  /// Refresca sin vaciar la lista; si falla, se queda con lo que hay.
  Future<void> refresh() async {
    if (state.loading || !state.fromGoogle) return;
    try {
      final mark = SaveQueue.instance.mark;
      final people = censusFromRows(
        await fetchCensusRows(source.sheetId, background: true),
      );
      if (people.isEmpty) return;
      state = CensusState(
        people: SaveQueue.instance.apply(source.sheetId, people, mark),
        fileName: state.fileName,
        fromGoogle: true,
      );
    } catch (_) {}
  }

  Future<void> pickAndLoad() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'ods'],
    );

    if (result.isEmpty) return;

    final file = result.first;

    try {
      final bytes = await file.readAsBytes();
      await _run(file.name, () async => readCensus(bytes));
    } catch (_) {
      state = const CensusState(error: 'No se pudo leer el archivo');
    }
  }

  Future<List<String>> recuperarPersona(CensusPerson p, String centro) async {
    final avisos = await recuperarPersonaProxy(
      source.sheetId,
      p.phone,
      p.name,
      centro,
    );
    await loadFromGoogle();
    return avisos;
  }

  Future<List<String>> reclasificarPersona(
    CensusPerson p,
    String tipo,
    String provincia,
  ) {
    return reclasificarPersonaProxy(
      source.sheetId,
      p.phone,
      p.name,
      tipo,
      provincia,
    );
  }

  Future<List<String>> deletePerson(CensusPerson p) async {
    final avisos = await deletePersonProxy(
      source.sheetId,
      p.row,
      p.dni,
      p.phone,
      p.name,
    );
    await loadFromGoogle();
    return avisos;
  }

  Future<List<String>> bajaPersona(
    CensusPerson p,
    String tipo,
    String centro,
  ) async {
    final avisos = await bajaPersonaProxy(
      source.sheetId,
      p.phone,
      p.name,
      tipo,
      centro,
    );
    await loadFromGoogle();
    return avisos;
  }

  Future<void> savePerson(CensusPerson p, Map<String, String> changes) async {
    await saveCensusRow(source.sheetId, p, changes);
    final updated = CensusPerson(row: p.row, values: {...p.values, ...changes});
    state = CensusState(
      people: [for (final x in state.people) x.row == p.row ? updated : x],
      fileName: state.fileName,
      fromGoogle: true,
    );
  }
}

final _providers = <String, NotifierProvider<CensusNotifier, CensusState>>{};

NotifierProvider<CensusNotifier, CensusState> censusProviderFor(
  CensusSource s,
) => _providers.putIfAbsent(
  s.sheetId,
  () => NotifierProvider<CensusNotifier, CensusState>(() => CensusNotifier(s)),
);
