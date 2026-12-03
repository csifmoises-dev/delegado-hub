import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_google.dart';
import 'census_person.dart';
import 'census_reader.dart';
import 'census_source.dart';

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
  CensusState build() => const CensusState();

  Future<void> _run(
    String name,
    Future<List<CensusPerson>> Function() job, {
    bool fromGoogle = false,
  }) async {
    state = const CensusState(loading: true);
    try {
      state = CensusState(
        people: await job(),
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

  Future<void> pickAndLoad() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'ods'],
      withData: true,
    );
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    final bytes = f.bytes;
    if (bytes == null) {
      state = const CensusState(error: 'No se pudo leer el archivo');
      return;
    }
    await _run(f.name, () async => readCensus(bytes));
  }

  Future<void> savePerson(
    CensusPerson p,
    Map<String, String> changes,
  ) async {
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
) =>
    _providers.putIfAbsent(
      s.sheetId,
      () => NotifierProvider<CensusNotifier, CensusState>(
        () => CensusNotifier(s),
      ),
    );
