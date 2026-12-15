// lib/features/inbox/auto_sender.dart
import 'package:cloud_firestore/cloud_firestore.dart';

import '../channels/channel_sender.dart';
import '../groups/group_model.dart';
import '../groups/groups_repository.dart';
import '../messages/history_repository.dart';
import '../settings/bot_token_store.dart';
import 'auto_settings.dart';
import 'group_proposer.dart';
import 'keep_alive.dart';
import 'pending_repository.dart';
import 'telegram_forwarder.dart';

const _bulk = 12;

/// Envío automático de los carteles de Pendientes que entraron con el
/// interruptor activado. Solo envía lo seguro y sin dudas; lo demás queda en
/// Pendientes con una nota. Funciona mientras la app esté abierta.
class AutoSender {
  static bool _running = false;
  static bool _watch = false;
  static final String _me = DateTime.now().microsecondsSinceEpoch
      .toRadixString(36);

  /// Último error de una pasada (se muestra en Pendientes).
  static String lastError = '';

  /// Hay algo programado o enviándose: conviene seguir mirando.
  static bool get watching => _watch;

  static Future<void> runDue(String author, {bool force = false}) async {
    if (_running || (!force && !_watch)) return;
    _running = true;
    try {
      await _pass(author);
    } catch (e) {
      lastError = '$e';
    } finally {
      await KeepAlive.sync(_watch);
      _running = false;
    }
  }

  static Future<void> _pass(String author) async {
    lastError = '';
    final cfg = await AutoSettings.load();
    final repo = PendingRepository();
    final entries = await repo.loadAll();
    final now = DateTime.now();
    final mine = [
      for (final e in entries)
        if (e.autoEligible) e,
    ];
    if (!cfg.enabled) {
      for (final e in mine) {
        if (e.autoState == 'scheduled') {
          await repo.setAuto(e.id, {
            'autoState': 'cancelled',
            'autoNote': 'Envío automático desactivado.',
          });
        }
      }
      _watch = false;
      return;
    }
    bool due(PendingEntry e) {
      if (e.autoState == '') return true;
      if (e.autoState == 'scheduled') {
        final at = e.autoAt;
        return at == null || !at.isAfter(now);
      }
      if (e.autoState == 'sending') {
        final cu = e.claimUntil;
        return cu == null || !cu.isAfter(now);
      }
      return false;
    }

    final work = [
      for (final e in mine)
        if (due(e)) e,
    ];
    var watch = mine.any((e) => !due(e) && e.autoBusy);
    if (work.isNotEmpty) {
      final token = (await BotTokenStore().read()).trim();
      if (token.isEmpty) {
        lastError = 'Falta el token del bot en Ajustes.';
        _watch = false;
        return;
      }
      final groups = await GroupsRepository().watchAll().first;
      final byId = {for (final g in groups) g.id: g};
      final fwd = TelegramForwarder(token);
      for (final e in work) {
        try {
          if (await _handle(repo, e, groups, byId, cfg, fwd, author)) {
            watch = true;
          }
        } catch (err) {
          lastError = '$err';
        }
      }
    }
    _watch = watch;
  }

  /// Devuelve true si el pendiente queda programado o en curso.
  static Future<bool> _handle(
    PendingRepository repo,
    PendingEntry e,
    List<Group> groups,
    Map<String, Group> byId,
    AutoConfig cfg,
    TelegramForwarder fwd,
    String author,
  ) async {
    if (e.autoState == '') {
      final p = proposeFor('${e.item.text} ${e.ocrText}', groups);
      final wc = [
        for (final g in p.groups)
          if (g.telegramChatId.isNotEmpty) g,
      ];
      if (!p.safe || p.doubts.isNotEmpty || wc.isEmpty) {
        final why = p.doubts.isNotEmpty
            ? 'Hay dudas (${p.note}).'
            : (p.note.isEmpty ? 'Sin propuesta segura.' : '${p.note}.');
        await repo.setAuto(e.id, {
          'autoState': 'doubt',
          'autoNote': '$why Elige los grupos a mano.',
        });
        return false;
      }
      final ids = [for (final g in wc) g.id];
      if (wc.length > _bulk && cfg.generalDelayMin > 0) {
        await repo.setAuto(e.id, {
          'autoState': 'scheduled',
          'autoAt': Timestamp.fromDate(
            DateTime.now().add(Duration(minutes: cfg.generalDelayMin)),
          ),
          'autoTargets': ids,
          'autoNote': 'aviso a ${wc.length} canales',
        });
        return true;
      }
      await repo.setAuto(e.id, {'autoTargets': ids});
      return _deliver(repo, e.copyWith(autoTargets: ids), wc, fwd, author);
    }
    final targets = [
      for (final id in e.autoTargets)
        if (byId[id] != null) byId[id]!,
    ];
    return _deliver(repo, e, targets, fwd, author);
  }

  static Future<SendResult> _copy(
    TelegramForwarder fwd,
    PendingEntry e,
    Group g,
  ) async {
    var r = const SendResult.fail('Sin intentar');
    for (var a = 0; a < 4; a++) {
      r = await fwd.copy(
        fromChatId: e.item.chatId,
        messageId: e.item.messageId,
        destination: g.telegramChatId,
      );
      if (r.ok) return r;
      final m = RegExp(r'retry after (\d+)').firstMatch(r.error ?? '');
      if (m == null) return r;
      final w = int.parse(m.group(1)!);
      await Future.delayed(
        Duration(seconds: (w < 1 ? 1 : (w > 60 ? 60 : w)) + 1),
      );
    }
    return r;
  }

  static Map<String, bool> _collapse(Map<String, bool> r) {
    if (r.length <= 12) return r;
    final ok = r.values.where((v) => v).length;
    return {
      'Enviado a $ok de ${r.length} grupos': ok == r.length,
      for (final x in r.entries)
        if (!x.value) x.key: false,
    };
  }

  static Future<bool> _deliver(
    PendingRepository repo,
    PendingEntry e,
    List<Group> targets,
    TelegramForwarder fwd,
    String author,
  ) async {
    final todo = [
      for (final g in targets)
        if (!e.sentTo.contains(g.id) && g.telegramChatId.isNotEmpty) g,
    ];
    if (todo.isEmpty) {
      if (targets.isNotEmpty && targets.every((g) => e.sentTo.contains(g.id))) {
        await repo.delete(e.id);
      } else {
        await repo.setAuto(e.id, {
          'autoState': 'error',
          'autoNote': 'No había destinos con canal.',
        });
      }
      return false;
    }
    final ok = await repo.claim(e.id, _me, todo.length * 4 + 120);
    if (!ok) return true;
    await repo.setAuto(e.id, {
      'autoState': 'sending',
      'autoProgress': 0,
      'autoNote': 'Enviando a ${todo.length} grupos',
    });
    final results = <String, bool>{};
    var batch = <String>[];
    final pace = todo.length > _bulk;
    for (var i = 0; i < todo.length; i++) {
      final g = todo[i];
      final r = await _copy(fwd, e, g);
      results[g.name] = r.ok;
      if (r.ok) batch.add(g.id);
      final last = i == todo.length - 1;
      if (batch.length >= 10 || (last && batch.isNotEmpty)) {
        await repo.markSent(e.id, batch);
        batch = <String>[];
      }
      if (i % 5 == 4 || last) {
        await repo.setAuto(e.id, {
          'autoProgress': i + 1,
          'claimUntil': Timestamp.fromDate(
            DateTime.now().add(const Duration(minutes: 3)),
          ),
        });
      }
      if (pace && !last) {
        await Future.delayed(const Duration(milliseconds: 1500));
      }
    }
    final failed = [
      for (final x in results.entries)
        if (!x.value) x.key,
    ];
    final okNames = [
      for (final x in results.entries)
        if (x.value) x.key,
    ];
    final label = e.item.text.isNotEmpty ? e.item.text : e.item.fileLabel;
    var histOk = true;
    try {
      await HistoryRepository().add(
        text: label,
        author: author,
        results: _collapse(results),
        sentTo: okNames,
        failedTo: failed,
        files: e.item.fileId.isEmpty
            ? const <HistoryFile>[]
            : [
                HistoryFile(
                  id: e.item.fileId,
                  thumb: e.item.fileLabel.toLowerCase().endsWith('.pdf')
                      ? ''
                      : e.item.fileId,
                  label: e.item.fileLabel,
                ),
              ],
      );
    } catch (_) {
      histOk = false;
    }
    if (failed.isEmpty) {
      await repo.delete(e.id);
    } else {
      final shown = failed.take(3).join(', ');
      final more = failed.length > 3 ? ' y ${failed.length - 3} más' : '';
      await repo.setAuto(e.id, {
        'autoState': 'error',
        'autoNote':
            'Fallaron ${failed.length}: $shown$more. Al reintentar a mano solo se envía a los que faltan.'
            '${histOk ? "" : " (No se guardó en el historial.)"}',
      });
    }
    return false;
  }
}