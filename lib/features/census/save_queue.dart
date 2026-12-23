// lib/features/census/save_queue.dart
import 'census_google.dart';
import 'census_person.dart';
import 'census_source.dart';

class SaveJob {
  SaveJob(this.source, this.person, this.changes);

  final CensusSource source;
  final CensusPerson person;
  final Map<String, String> changes;

  /// Orden en que se termino de guardar; null = pendiente.
  int? done;

  bool isSame(CensusPerson x) {
    if (person.dni.isNotEmpty) {
      final nuevo = changes[CensusKeys.dni] ?? '';
      return x.dni == person.dni || (nuevo.isNotEmpty && x.dni == nuevo);
    }
    return x.row == person.row &&
        (x.name == person.name || x.name == changes[CensusKeys.name]);
  }
}

/// Guarda las fichas de una en una, en segundo plano.
class SaveQueue {
  SaveQueue._();
  static final instance = SaveQueue._();

  final _jobs = <SaveJob>[];
  final _listeners = <void Function(SaveJob)>{};
  Future<void> _tail = Future.value();
  int _done = 0;
  int fails = 0;
  void Function(SaveJob job, Object error)? onError;

  int get mark => _done;
  Future<void> get idle => _tail;

  void addFailListener(void Function(SaveJob) f) => _listeners.add(f);
  void removeFailListener(void Function(SaveJob) f) => _listeners.remove(f);

  void add(SaveJob job) {
    _jobs.add(job);
    _tail = _tail.then((_) => _run(job));
  }

  Future<void> _run(SaveJob job) async {
    try {
      await saveCensusRow(job.source.sheetId, job.person, job.changes);
      job.done = ++_done;
    } catch (e) {
      fails++;
      _jobs.remove(job);
      try {
        for (final f in [..._listeners]) {
          f(job);
        }
      } finally {
        onError?.call(job, e);
      }
    }
  }

  /// Pone sobre lo leido lo que aun no estaba guardado al empezar a leer.
  List<CensusPerson> apply(
    String sheetId,
    List<CensusPerson> people,
    int desde,
  ) {
    var out = people;
    for (final j in _jobs) {
      final done = j.done;
      if (j.source.sheetId != sheetId || (done != null && done <= desde)) {
        continue;
      }
      out = [
        for (final x in out)
          j.isSame(x)
              ? CensusPerson(row: x.row, values: {...x.values, ...j.changes})
              : x,
      ];
    }
    return out;
  }
}