import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// true cuando el teléfono tiene alguna red (wifi, datos móviles o cable).
/// Tener red no garantiza llegar al servidor: por eso la cola también reintenta cuando falla el envío.
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  yield _online(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(_online).distinct();
});

bool _online(List<ConnectivityResult> results) => results.any((r) => r != ConnectivityResult.none);
