import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../config/env.dart';
import '../network/api_client.dart';
import '../sync/queued_request.dart';
import 'location_service.dart';

class TrackingState {
  const TrackingState({this.active = false, this.lastPosition, this.pointsSent = 0, this.error});

  final bool active;
  final Position? lastPosition;
  final int pointsSent;
  final String? error;

  TrackingState copyWith({bool? active, Position? lastPosition, int? pointsSent, String? error, bool clearError = false}) {
    return TrackingState(
      active: active ?? this.active,
      lastPosition: lastPosition ?? this.lastPosition,
      pointsSent: pointsSent ?? this.pointsSent,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Rastreo GPS en tiempo real: junta puntos y los manda en lotes a POST /driver/tracking.
/// Sin señal, cada lote queda en la cola offline y llega después en orden.
class TrackingController extends Notifier<TrackingState> {
  StreamSubscription<Position>? _sub;
  Timer? _flushTimer;
  final List<Map<String, dynamic>> _buffer = [];

  static const _flushEvery = Duration(seconds: 30);
  static const _maxBatch = 20;

  @override
  TrackingState build() {
    ref.onDispose(_stopInternal);
    return const TrackingState();
  }

  Future<void> start() async {
    if (state.active) return;
    final location = ref.read(locationServiceProvider);
    try {
      await location.ensurePermission();
    } on LocationException catch (e) {
      state = state.copyWith(error: e.message);
      return;
    }
    _sub = location.stream(distanceFilterMeters: Env.trackingDistanceMeters).listen(
      _onPosition,
      onError: (Object e) => state = state.copyWith(error: 'GPS: $e'),
    );
    _flushTimer = Timer.periodic(_flushEvery, (_) => _flush());
    state = state.copyWith(active: true, clearError: true);
  }

  Future<void> stop() async {
    await _flush();
    _stopInternal();
    state = state.copyWith(active: false);
  }

  void _stopInternal() {
    _sub?.cancel();
    _sub = null;
    _flushTimer?.cancel();
    _flushTimer = null;
  }

  void _onPosition(Position p) {
    _buffer.add({
      'lat': p.latitude,
      'lng': p.longitude,
      'accuracy': p.accuracy,
      'speed': p.speed,
      'heading': p.heading,
      'recorded_at': p.timestamp.toUtc().toIso8601String(),
    });
    state = state.copyWith(lastPosition: p, clearError: true);
    if (_buffer.length >= _maxBatch) _flush();
  }

  Future<void> _flush() async {
    if (_buffer.isEmpty) return;
    final points = List<Map<String, dynamic>>.of(_buffer);
    _buffer.clear();
    final request = QueuedRequest(
      id: ApiClient.newOperationId(),
      kind: QueueKind.tracking,
      method: 'POST',
      path: '/driver/tracking',
      body: {'points': points},
      createdAt: DateTime.now(),
    );
    try {
      await ref.read(apiClientProvider).sendOrQueue(request);
      state = state.copyWith(pointsSent: state.pointsSent + points.length);
    } catch (e) {
      state = state.copyWith(error: 'No se pudieron enviar puntos GPS: $e');
    }
  }
}

final trackingControllerProvider = NotifierProvider<TrackingController, TrackingState>(TrackingController.new);
