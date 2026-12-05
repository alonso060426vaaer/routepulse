import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/ui/ui.dart';
import '../../domain/entities/delivery.dart';

/// Tono de cada estado: pendiente ámbar, en camino azul acero, entregado salvia,
/// incidencia y no entregado terracota.
Tone toneFor(BuildContext context, DeliveryStatus s) {
  final t = context.tones;
  return switch (s) {
    DeliveryStatus.delivered => t.success,
    DeliveryStatus.pending => t.warning,
    DeliveryStatus.inTransit => t.info,
    DeliveryStatus.incident || DeliveryStatus.failed => t.danger,
  };
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.pendingSync = false});

  final DeliveryStatus status;

  /// Cambiado en el teléfono y aún sin enviar.
  final bool pendingSync;

  @override
  Widget build(BuildContext context) {
    return AppBadge(
      label: pendingSync ? '${status.label} · por enviar' : status.label,
      tone: toneFor(context, status),
    );
  }
}
