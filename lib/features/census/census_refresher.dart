// lib/features/census/census_refresher.dart
import 'dart:async';

import 'package:flutter/widgets.dart';

import 'census_google.dart';

class CensusRefresher with WidgetsBindingObserver {
  CensusRefresher({
    required this.sheetId,
    required this.onRows,
    this.isBusy,
    this.every = const Duration(minutes: 3),
  });

  final String sheetId;
  final void Function(List<List<Object?>> rows) onRows;
  final bool Function()? isBusy;
  final Duration every;

  Timer? _timer;
  bool _running = false;
  String _last = '';

  void seed(List<List<Object?>> rows) => _last = _signature(rows);

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer?.cancel();
    _timer = Timer.periodic(every, (_) => refresh());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    if (_running || (isBusy?.call() ?? false)) return;
    _running = true;
    try {
      final rows = await fetchCensusRows(sheetId, background: true);
      final sig = _signature(rows);
      if (sig == _last) return;
      _last = sig;
      onRows(rows);
    } catch (_) {
      // Se queda con los datos que tiene y reintenta en el siguiente ciclo.
    } finally {
      _running = false;
    }
  }

  static String _signature(List<List<Object?>> rows) {
    final b = StringBuffer();
    for (final r in rows) {
      b.writeAll(r, '\u0001');
      b.write('\u0002');
    }
    final s = b.toString();
    return '${s.length}:${s.hashCode}';
  }
}
