import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/location/tracking_controller.dart';
import '../../../../core/sync/sync_queue.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_mode_controller.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/ui/ui.dart';
import '../controllers/auth_controller.dart';

/// Cuenta: perfil, ubicación en vivo, envíos pendientes, apariencia y cierre de sesión.
/// Bloques separados por 24, cada uno con su encabezado de sección.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final pending = ref.read(queueCountsProvider).asData?.value.total ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: Text(pending > 0
            ? 'Hay $pending operaciones sin enviar y se perderán. Conéctate y envíalas antes de salir.'
            : 'Se borrará la ruta guardada en este teléfono.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          AppButton(
            variant: AppButtonVariant.destructiveFilled,
            label: 'Cerrar sesión',
            expand: false,
            compact: true,
            onPressed: () => Navigator.pop(c, true),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(trackingControllerProvider.notifier).stop();
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final tracking = ref.watch(trackingControllerProvider);
    final counts = ref.watch(queueCountsProvider).asData?.value;
    final themeMode = ref.watch(themeModeProvider);
    final p = context.palette;
    final t = context.tones;
    final text = context.text;
    final pending = counts?.pending ?? 0;
    final failed = counts?.failed ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text('Cuenta', style: text.titleLarge), toolbarHeight: 64),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.x1, AppSpace.screen, AppSpace.x4),
        children: [
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.surfaceSubtle, shape: BoxShape.circle, border: Border.all(color: p.border)),
                  child: Text(user?.initials ?? '?', style: text.titleSmall?.copyWith(color: p.textSecondary)),
                ),
                const SizedBox(width: AppSpace.x1_5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? '', style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        [user?.email ?? '', if (user?.vehiclePlate != null) user!.vehiclePlate!].where((s) => s.isNotEmpty).join('  ·  '),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (user?.isSupervisor ?? false) AppBadge(label: 'Supervisor', tone: t.info, dot: false),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          const SectionHeader(title: 'Ubicación en vivo'),
          const SizedBox(height: AppSpace.x1),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  value: tracking.active,
                  onChanged: (on) => on
                      ? ref.read(trackingControllerProvider.notifier).start()
                      : ref.read(trackingControllerProvider.notifier).stop(),
                  title: const Text('Compartir ubicación'),
                  subtitle: Text(tracking.active
                      ? '${tracking.pointsSent} puntos enviados${tracking.lastPosition != null ? ' · último a las ${Fmt.time(tracking.lastPosition!.timestamp)}' : ''}'
                      : 'Tu supervisor ve tu posición mientras esté activa.'),
                ),
                if (tracking.error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.x2, 0, AppSpace.x2, AppSpace.x2),
                    child: Notice(message: tracking.error!, tone: t.danger),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          const SectionHeader(title: 'Envíos'),
          const SizedBox(height: AppSpace.x1),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    StatusDot(color: pending == 0 ? t.success.solid : t.warning.solid),
                    const SizedBox(width: AppSpace.x1),
                    Expanded(child: Text(pending == 0 ? 'Todo enviado' : '$pending operaciones por enviar', style: text.titleSmall)),
                    AppButton.ghost(
                      label: 'Enviar ya',
                      onPressed: () async {
                        final r = await ref.read(syncServiceProvider).syncNow(force: true);
                        if (!context.mounted || r.skipped) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enviadas: ${r.sent} · Rechazadas: ${r.failed}')));
                      },
                    ),
                  ],
                ),
                Text('Entregas, incidencias, escaneos y GPS registrados sin señal.', style: text.bodySmall),
                if (failed > 0) ...[
                  const SizedBox(height: AppSpace.x1_5),
                  Notice(
                    tone: t.danger,
                    icon: Symbols.error,
                    title: '$failed rechazadas por el servidor',
                    message: 'Revísalas con tu supervisor antes de reintentar.',
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton.ghost(label: 'Reintentar rechazadas', onPressed: () => ref.read(syncQueueProvider).retryFailed()),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          const SectionHeader(title: 'Apariencia'),
          const SizedBox(height: AppSpace.x1),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ],
            selected: {themeMode},
            onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
          ),
          const SizedBox(height: AppSpace.x4),
          AppButton.destructive(label: 'Cerrar sesión', icon: Symbols.logout, onPressed: () => _logout(context, ref)),
        ],
      ),
    );
  }
}
