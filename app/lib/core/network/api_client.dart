import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../config/env.dart';
import '../storage/session_storage.dart';
import '../storage/web_evidence_store.dart';
import '../sync/queued_request.dart';
import '../sync/sync_queue.dart';
import 'api_exception.dart';

/// Avisa a quien escuche (el controlador de sesión) que el servidor respondió 401.
class SessionEvents {
  final _expired = StreamController<void>.broadcast();
  Stream<void> get expired => _expired.stream;
  void notifyExpired() => _expired.add(null);
  Future<void> dispose() => _expired.close();
}

final sessionEventsProvider = Provider<SessionEvents>((ref) {
  final events = SessionEvents();
  ref.onDispose(events.dispose);
  return events;
});

/// Cliente HTTP de RoutePulse Pro.
///  - Inyecta el JWT en cada petición (interceptor).
///  - Tiempos de espera pensados para datos móviles (subida de fotos incluida).
///  - Convierte cualquier falla en ApiException con un mensaje claro.
///  - sendOrQueue(): si no hay señal, guarda la operación en la cola offline y la reenvía sola después.
class ApiClient {
  ApiClient({required SessionStorage session, required SyncQueue queue, required SessionEvents events})
      : _session = session,
        _queue = queue,
        _events = events,
        _dio = Dio(
          BaseOptions(
            baseUrl: Env.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 30),
            responseType: ResponseType.json,
            headers: const {
              HttpHeaders.acceptHeader: 'application/json',
              'X-Client': 'RoutePulsePro-mobile',
            },
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['auth'] != false) {
            final token = await _session.readToken();
            if (token != null && token.isNotEmpty) {
              options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401 && error.requestOptions.extra['auth'] != false) {
            _events.notifyExpired();
          }
          handler.next(error);
        },
      ),
    );
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(requestHeader: false, responseHeader: false, requestBody: true, responseBody: false));
    }
  }

  final Dio _dio;
  final SessionStorage _session;
  final SyncQueue _queue;
  final SessionEvents _events;
  static const _uuid = Uuid();

  static String newOperationId() => _uuid.v4();

  void _checkConfig() {
    if (!Env.isConfigured) {
      throw const ApiException(
        ApiErrorType.config,
        'Falta la dirección de la API. Compila con --dart-define=API_URL=https://tu-servidor/api/v1',
      );
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    _checkConfig();
    try {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<dynamic> post(String path, {Object? data, bool auth = true, String? idempotencyKey}) async {
    _checkConfig();
    try {
      final res = await _dio.post<dynamic>(
        path,
        data: data,
        options: Options(
          extra: {'auth': auth},
          headers: idempotencyKey == null ? null : {'Idempotency-Key': idempotencyKey},
        ),
      );
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Envía campos + archivos (firma PNG, foto JPG) como multipart/form-data.
  Future<dynamic> postMultipart(
    String path, {
    required Map<String, dynamic> fields,
    Map<String, String> files = const {},
    String? idempotencyKey,
    void Function(int sent, int total)? onProgress,
  }) async {
    _checkConfig();
    final form = FormData();
    fields.forEach((key, value) {
      if (value != null) form.fields.add(MapEntry(key, '$value'));
    });
    for (final entry in files.entries) {
      if (WebEvidenceStore.owns(entry.value)) {
        // Versión web: la evidencia está en memoria, no en disco.
        final bytes = WebEvidenceStore.read(entry.value);
        if (bytes == null) {
          throw ApiException(ApiErrorType.unknown, 'Falta el archivo de evidencia "${entry.key}" (se recargó la página).');
        }
        form.files.add(MapEntry(entry.key, MultipartFile.fromBytes(bytes, filename: WebEvidenceStore.fileName(entry.value))));
        continue;
      }
      final file = File(entry.value);
      if (!file.existsSync()) {
        throw ApiException(ApiErrorType.unknown, 'Falta el archivo de evidencia "${entry.key}" en el teléfono.');
      }
      form.files.add(MapEntry(entry.key, await MultipartFile.fromFile(entry.value, filename: file.uri.pathSegments.last)));
    }
    try {
      final res = await _dio.post<dynamic>(
        path,
        data: form,
        onSendProgress: onProgress,
        options: Options(headers: idempotencyKey == null ? null : {'Idempotency-Key': idempotencyKey}),
      );
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Ejecuta una operación guardada (o recién creada) contra la API.
  Future<dynamic> execute(QueuedRequest r) {
    if (r.files.isNotEmpty) {
      return postMultipart(r.path, fields: r.body ?? const {}, files: r.files, idempotencyKey: r.id);
    }
    switch (r.method.toUpperCase()) {
      case 'POST':
        return post(r.path, data: r.body, idempotencyKey: r.id);
      default:
        return _send(r.method, r.path, data: r.body, idempotencyKey: r.id);
    }
  }

  Future<dynamic> _send(String method, String path, {Object? data, String? idempotencyKey}) async {
    _checkConfig();
    try {
      final res = await _dio.request<dynamic>(
        path,
        data: data,
        options: Options(method: method, headers: idempotencyKey == null ? null : {'Idempotency-Key': idempotencyKey}),
      );
      return res.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Intenta enviar ya. Si no hay señal o el servidor no responde, la operación queda en la cola
  /// (SQLite) y SyncService la reenvía cuando vuelva la conexión. Los errores de datos (422, 403...)
  /// sí se devuelven para que el conductor los vea.
  Future<SendOutcome> sendOrQueue(QueuedRequest request) async {
    try {
      await execute(request);
      return SendOutcome.sent;
    } on ApiException catch (e) {
      if (e.isConnectivity) {
        await _queue.add(request);
        return SendOutcome.queued;
      }
      if (e.type == ApiErrorType.conflict) return SendOutcome.sent; // ya estaba registrada
      rethrow;
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    session: ref.watch(sessionStorageProvider),
    queue: ref.watch(syncQueueProvider),
    events: ref.watch(sessionEventsProvider),
  );
});
