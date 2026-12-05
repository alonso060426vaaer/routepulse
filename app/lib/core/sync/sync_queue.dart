import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../storage/local_database.dart';
import 'queued_request.dart';

/// Cola persistente (SQLite) de operaciones que no pudieron enviarse por falta de señal.
class SyncQueue {
  SyncQueue(this._db);

  final LocalDatabase _db;
  final _changes = StreamController<void>.broadcast();

  /// Avisa cada vez que la cola cambia (para el contador "pendientes de enviar").
  Stream<void> get changes => _changes.stream;

  Future<void> add(QueuedRequest request) async {
    await _db.db.insert('sync_queue', request.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
    _changes.add(null);
  }

  /// Operaciones listas para intentarse ahora, en el orden en que se hicieron.
  Future<List<QueuedRequest>> due({int limit = 25}) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _db.db.query(
      'sync_queue',
      where: "status = 'pending' AND (next_attempt_at IS NULL OR next_attempt_at <= ?)",
      whereArgs: [now],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(QueuedRequest.fromRow).toList();
  }

  Future<void> remove(String id) async {
    await _db.db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
    _changes.add(null);
  }

  /// Reintento con espera creciente: 15 s, 30 s, 1 min, 2 min... hasta 15 min.
  Future<void> scheduleRetry(QueuedRequest r, String error) async {
    final attempts = r.attempts + 1;
    final seconds = math.min(900, 15 * math.pow(2, attempts - 1).toInt());
    await _db.db.update(
      'sync_queue',
      {
        'attempts': attempts,
        'last_error': error,
        'next_attempt_at': DateTime.now().toUtc().add(Duration(seconds: seconds)).toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [r.id],
    );
    _changes.add(null);
  }

  /// El servidor rechazó la operación (datos no válidos): queda guardada para revisarla, no se reintenta sola.
  Future<void> markFailed(QueuedRequest r, String error) async {
    await _db.db.update(
      'sync_queue',
      {'status': QueueStatus.failed.name, 'attempts': r.attempts + 1, 'last_error': error},
      where: 'id = ?',
      whereArgs: [r.id],
    );
    _changes.add(null);
  }

  /// Vuelve a poner en cola lo que el servidor rechazó (por ejemplo después de corregir algo en el backend).
  Future<void> retryFailed() async {
    await _db.db.update('sync_queue', {'status': QueueStatus.pending.name, 'next_attempt_at': null},
        where: 'status = ?', whereArgs: [QueueStatus.failed.name]);
    _changes.add(null);
  }

  /// Hace que todo lo pendiente pueda intentarse ya (cuando vuelve la señal).
  Future<void> wakeUp() async {
    await _db.db.update('sync_queue', {'next_attempt_at': null}, where: "status = 'pending'");
  }

  Future<QueueCounts> counts() async {
    final rows = await _db.db.rawQuery('SELECT status, COUNT(*) AS n FROM sync_queue GROUP BY status');
    var pending = 0;
    var failed = 0;
    for (final r in rows) {
      final n = (r['n'] as int?) ?? 0;
      if (r['status'] == QueueStatus.failed.name) {
        failed = n;
      } else {
        pending += n;
      }
    }
    return QueueCounts(pending: pending, failed: failed);
  }

  Future<void> dispose() => _changes.close();
}

class QueueCounts {
  const QueueCounts({required this.pending, required this.failed});
  final int pending;
  final int failed;
  int get total => pending + failed;
}

final syncQueueProvider = Provider<SyncQueue>((ref) {
  final queue = SyncQueue(ref.watch(localDatabaseProvider));
  ref.onDispose(queue.dispose);
  return queue;
});

/// Contador en vivo de lo que falta enviar.
final queueCountsProvider = StreamProvider<QueueCounts>((ref) async* {
  final queue = ref.watch(syncQueueProvider);
  yield await queue.counts();
  await for (final _ in queue.changes) {
    yield await queue.counts();
  }
});
