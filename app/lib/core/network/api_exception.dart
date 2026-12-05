import 'dart:io';

import 'package:dio/dio.dart';

enum ApiErrorType { config, network, timeout, unauthorized, forbidden, notFound, conflict, validation, server, cancelled, unknown }

/// Error único que ve el resto de la app, venga de Dio, del servidor o de la falta de señal.
class ApiException implements Exception {
  const ApiException(this.type, this.message, {this.statusCode, this.fieldErrors = const {}});

  final ApiErrorType type;
  final String message;
  final int? statusCode;

  /// Errores por campo (formato Laravel `errors: {campo: [..]}` o ProblemDetails de .NET).
  final Map<String, List<String>> fieldErrors;

  /// Sin señal o sin respuesta: la operación puede ir a la cola y reintentarse.
  bool get isConnectivity => type == ApiErrorType.network || type == ApiErrorType.timeout;

  @override
  String toString() => message;

  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorType.timeout, 'El servidor tardó demasiado en responder.');
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorType.network, 'Sin conexión con el servidor.');
      case DioExceptionType.cancel:
        return const ApiException(ApiErrorType.cancelled, 'Operación cancelada.');
      case DioExceptionType.badCertificate:
        return const ApiException(ApiErrorType.network, 'Certificado del servidor no válido.');
      case DioExceptionType.badResponse:
        return _fromResponse(e.response);
      case DioExceptionType.unknown:
        if (e.error is SocketException || e.error is HttpException) {
          return const ApiException(ApiErrorType.network, 'Sin conexión con el servidor.');
        }
        return ApiException(ApiErrorType.unknown, 'Error inesperado: ${e.message ?? e.error}');
    }
  }

  static ApiException _fromResponse(Response<dynamic>? r) {
    final code = r?.statusCode ?? 0;
    final data = r?.data;
    final serverMessage = _message(data);
    final fields = _fieldErrors(data);
    if (code == 401) {
      return ApiException(ApiErrorType.unauthorized, serverMessage ?? 'Tu sesión venció. Vuelve a ingresar.', statusCode: code);
    }
    if (code == 403) {
      return ApiException(ApiErrorType.forbidden, serverMessage ?? 'No tienes permiso para esta acción.', statusCode: code);
    }
    if (code == 404) {
      return ApiException(ApiErrorType.notFound, serverMessage ?? 'No se encontró el recurso.', statusCode: code);
    }
    if (code == 409) {
      return ApiException(ApiErrorType.conflict, serverMessage ?? 'La operación ya estaba registrada.', statusCode: code);
    }
    if (code == 422 || code == 400) {
      final first = fields.values.expand((m) => m).firstOrNull;
      return ApiException(ApiErrorType.validation, first ?? serverMessage ?? 'Datos no válidos.', statusCode: code, fieldErrors: fields);
    }
    if (code >= 500) {
      return ApiException(ApiErrorType.server, 'El servidor tuvo un problema ($code). Intenta de nuevo.', statusCode: code);
    }
    return ApiException(ApiErrorType.unknown, serverMessage ?? 'Respuesta inesperada ($code).', statusCode: code);
  }

  static String? _message(Object? data) {
    if (data is Map) {
      for (final k in const ['message', 'title', 'error', 'detail']) {
        final v = data[k];
        if (v is String && v.trim().isNotEmpty) return v;
      }
    }
    return null;
  }

  static Map<String, List<String>> _fieldErrors(Object? data) {
    if (data is! Map) return const {};
    final errors = data['errors'];
    if (errors is! Map) return const {};
    final out = <String, List<String>>{};
    errors.forEach((key, value) {
      if (value is List) {
        out['$key'] = value.map((e) => '$e').toList();
      } else if (value != null) {
        out['$key'] = ['$value'];
      }
    });
    return out;
  }
}
