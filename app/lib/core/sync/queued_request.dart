import 'dart:convert';

/// Una operación que debe llegar a la API tarde o temprano (entrega, incidencia, escaneo, puntos GPS).
/// Su id viaja como cabecera Idempotency-Key: si se reintenta, el servidor no la registra dos veces.
class QueuedRequest {
  const QueuedRequest({
    required this.id,
    required this.kind,
    required this.method,
    required this.path,
    required this.createdAt,
    this.body,
    this.files = const {},
    this.referenceId,
    this.attempts = 0,
    this.nextAttemptAt,
    this.lastError,
    this.status = QueueStatus.pending,
  });

  final String id;
  final QueueKind kind;
  final String method;
  final String path;
  final Map<String, dynamic>? body;

  /// Archivos a subir como multipart: nombre del campo -> ruta local.
  final Map<String, String> files;

  /// Id de la entrega relacionada (para mostrar qué falta enviar).
  final String? referenceId;
  final DateTime createdAt;
  final int attempts;
  final DateTime? nextAttemptAt;
  final String? lastError;
  final QueueStatus status;

  Map<String, Object?> toRow() => {
        'id': id,
        'kind': kind.name,
        'method': method,
        'path': path,
        'body': body == null ? null : jsonEncode(body),
        'files': files.isEmpty ? null : jsonEncode(files),
        'reference_id': referenceId,
        'created_at': createdAt.toUtc().toIso8601String(),
        'attempts': attempts,
        'next_attempt_at': nextAttemptAt?.toUtc().toIso8601String(),
        'last_error': lastError,
        'status': status.name,
      };

  factory QueuedRequest.fromRow(Map<String, Object?> row) {
    final body = row['body'] as String?;
    final files = row['files'] as String?;
    final next = row['next_attempt_at'] as String?;
    return QueuedRequest(
      id: row['id']! as String,
      kind: QueueKind.values.byName(row['kind']! as String),
      method: row['method']! as String,
      path: row['path']! as String,
      body: body == null ? null : Map<String, dynamic>.from(jsonDecode(body) as Map),
      files: files == null ? const {} : Map<String, String>.from(jsonDecode(files) as Map),
      referenceId: row['reference_id'] as String?,
      createdAt: DateTime.parse(row['created_at']! as String),
      attempts: (row['attempts'] as int?) ?? 0,
      nextAttemptAt: next == null ? null : DateTime.parse(next),
      lastError: row['last_error'] as String?,
      status: QueueStatus.values.byName(row['status']! as String),
    );
  }
}

enum QueueKind { delivery, incident, scan, tracking }

enum QueueStatus { pending, failed }

/// Resultado de una operación de campo: llegó al servidor o quedó guardada para enviarse sola.
enum SendOutcome { sent, queued }
