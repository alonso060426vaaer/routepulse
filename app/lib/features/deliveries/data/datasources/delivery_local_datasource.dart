import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/storage/local_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/delivery.dart';
import '../models/delivery_model.dart';

/// Copia local de la ruta del día para trabajar sin señal.
class DeliveryLocalDataSource {
  const DeliveryLocalDataSource(this._db);
  final LocalDatabase _db;

  /// Guarda lo que llegó del servidor SIN pisar las entregas cerradas en el teléfono que aún no se envían.
  Future<List<Delivery>> saveRoute(DateTime date, List<Delivery> fromServer) async {
    final day = Fmt.apiDate(date);
    return _db.db.transaction((txn) async {
      final pendingRows = await txn.query('deliveries', where: 'route_date = ? AND pending_sync = 1', whereArgs: [day]);
      final pending = {
        for (final r in pendingRows) r['id']! as String: DeliveryModel.fromJson(Map<String, dynamic>.from(jsonDecode(r['payload']! as String) as Map)),
      };
      await txn.delete('deliveries', where: 'route_date = ? AND pending_sync = 0', whereArgs: [day]);
      final merged = <Delivery>[];
      final batch = txn.batch();
      for (final d in fromServer) {
        final local = pending[d.id];
        // Si el servidor ya tiene el mismo estado, la cola ya envió el cambio: manda la versión del servidor.
        final serverCaughtUp = local != null && local.status == d.status;
        if (local == null || serverCaughtUp) {
          merged.add(d);
          batch.insert('deliveries', _row(day, d, pending: false), conflictAlgorithm: ConflictAlgorithm.replace);
        } else {
          merged.add(local);
        }
      }
      await batch.commit(noResult: true);
      return merged;
    });
  }

  Future<List<Delivery>> readRoute(DateTime date) async {
    final rows = await _db.db.query('deliveries', where: 'route_date = ?', whereArgs: [Fmt.apiDate(date)], orderBy: 'sequence ASC');
    return rows.map((r) => DeliveryModel.fromJson(Map<String, dynamic>.from(jsonDecode(r['payload']! as String) as Map))).toList();
  }

  Future<Delivery?> findById(String id) async {
    final rows = await _db.db.query('deliveries', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return DeliveryModel.fromJson(Map<String, dynamic>.from(jsonDecode(rows.first['payload']! as String) as Map));
  }

  /// Cambio hecho en el teléfono (entregada / incidencia). pendingSync = aún no llegó al servidor.
  Future<void> saveLocalChange(Delivery d, {required bool pendingSync}) async {
    final updated = d.copyWith(pendingSync: pendingSync, updatedAt: DateTime.now());
    final existing = await _db.db.query('deliveries', columns: ['route_date'], where: 'id = ?', whereArgs: [d.id], limit: 1);
    final day = existing.isEmpty ? Fmt.apiDate(DateTime.now()) : existing.first['route_date']! as String;
    await _db.db.insert('deliveries', _row(day, updated, pending: pendingSync), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Cuando la cola envió todo lo de una entrega, deja de estar "pendiente de enviar".
  Future<void> markSynced(String id) async {
    final d = await findById(id);
    if (d == null) return;
    await saveLocalChange(d, pendingSync: false);
  }

  Map<String, Object?> _row(String day, Delivery d, {bool? pending}) => {
        'id': d.id,
        'route_date': day,
        'sequence': d.sequence,
        'status': d.status.apiValue,
        'payload': jsonEncode(DeliveryModel.toJson(pending == null ? d : d.copyWith(pendingSync: pending))),
        'pending_sync': (pending ?? d.pendingSync) ? 1 : 0,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
}
