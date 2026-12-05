import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/connectivity.dart';
import '../../core/sync/sync_queue.dart';
import '../../core/sync/sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../ui/ui.dart';

/// Estado de envío en la barra superior: un punto y una palabra, sin cápsula de color.
/// Salvia = todo enviado · ámbar = hay pendientes o no hay señal. Tocarlo envía en ese momento.
class SyncStatusChip extends ConsumerWidget {
  const SyncStatusChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityProvider).asData?.value ?? true;
    final pending = ref.watch(queueCountsProvider).asData?.value.pending ?? 0;
    final t = context.tones;
    final tone = online && pending == 0 ? t.success : t.warning;
    final label = !online
        ? (pending > 0 ? 'Sin señal · $pending' : 'Sin señal')
        : (pending > 0 ? '$pending por enviar' : 'Sincronizado');

    return Semantics(
      button: true,
      label: '$label. Tocar para enviar ahora.',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () async {
          final report = await ref.read(syncServiceProvider).syncNow(force: true);
          if (!context.mounted || report.skipped) return;
          final msg = report.sent > 0 ? 'Se enviaron ${report.sent} operaciones.' : (online ? 'No hay nada pendiente.' : 'Sin señal: se enviará al reconectar.');
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1, vertical: AppSpace.x1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusDot(color: tone.solid),
              const SizedBox(width: 6),
              Text(label, style: context.text.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}
