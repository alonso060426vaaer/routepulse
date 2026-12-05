import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/ui/ui.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/sync_status_chip.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/delivery.dart';
import '../../domain/entities/route_summary.dart';
import '../controllers/route_controller.dart';
import '../widgets/delivery_card.dart';
import '../widgets/route_progress_card.dart';

/// Ruta del día. Composición (márgenes 16):
///   barra · "Ruta de hoy" 20/SemiBold + fecha y placa 13 gris · estado de envío a la derecha
///   8   · aviso sin conexión (solo si aplica)
///   KPI 2×2 (separación 12) · 16 · avance
///   24  · "Paradas  4" · 12 · filtros (32 de alto, separación 8) · 12 · lista (separación 8)
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final route = ref.watch(routeControllerProvider);
    final user = ref.watch(currentUserProvider);
    final p = context.palette;
    final text = context.text;
    final subtitle = [Fmt.dayShort(DateTime.now()), if (user?.vehiclePlate != null) user!.vehiclePlate!].join('  ·  ');

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.accentText,
          backgroundColor: p.surface,
          onRefresh: () => ref.read(routeControllerProvider.notifier).refresh(silent: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                toolbarHeight: 64,
                titleSpacing: AppSpace.screen,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ruta de hoy', style: text.titleLarge),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ),
                actions: const [SyncStatusChip(), SizedBox(width: AppSpace.x1)],
              ),
              ...route.when(
                loading: () => const [SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))],
                error: (e, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorState(
                      message: e is ApiException ? e.message : '$e',
                      onRetry: () => ref.read(routeControllerProvider.notifier).refresh(),
                    ),
                  ),
                ],
                data: (state) => [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.x1, AppSpace.screen, 0),
                    sliver: SliverList.list(
                      children: [
                        if (state.fromCache) ...[
                          Notice(
                            tone: context.tones.warning,
                            icon: Symbols.cloud_off,
                            message: 'Sin conexión. Ves la ruta guardada en el teléfono; lo que confirmes se enviará solo.',
                          ),
                          const SizedBox(height: AppSpace.x2),
                        ],
                        _KpiGrid(summary: state.summary),
                        const SizedBox(height: AppSpace.x2),
                        RouteProgressCard(summary: state.summary),
                        const SizedBox(height: AppSpace.x3),
                        SectionHeader(title: 'Paradas', count: state.deliveries.length),
                        const SizedBox(height: AppSpace.x1_5),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(child: _FilterBar(all: state.deliveries)),
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpace.x1_5)),
                  const _DeliveryList(),
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpace.x3)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends ConsumerWidget {
  const _KpiGrid({required this.summary});
  final RouteSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tones;
    final current = ref.watch(deliveryFilterProvider);
    final filter = ref.read(deliveryFilterProvider.notifier);
    // Solo se marca cuando hay un filtro elegido; "Todas" es el estado normal y no necesita resaltarse.
    KpiCard kpi(String label, int value, Tone? tone, DeliveryFilter f) => KpiCard(
          label: label,
          value: value,
          tone: tone,
          selected: current == f && f != DeliveryFilter.all,
          onTap: () => filter.set(current == f ? DeliveryFilter.all : f),
        );

    final items = [
      kpi('Totales', summary.total, null, DeliveryFilter.all),
      kpi('Entregadas', summary.completed, t.success, DeliveryFilter.delivered),
      kpi('Por visitar', summary.pending, t.warning, DeliveryFilter.pending),
      kpi('Incidencias', summary.incidents, t.danger, DeliveryFilter.incident),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        // 2 columnas en teléfono; 4 en tableta.
        final columns = box.maxWidth >= 600 ? 4 : 2;
        const gap = AppSpace.x1_5;
        final w = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final k in items) SizedBox(width: w, child: k)]);
      },
    );
  }
}

/// Filtros como segmentos de 32 px: el activo con fondo y texto de acento; cada uno con su conteo.
class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.all});
  final List<Delivery> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(deliveryFilterProvider);
    final p = context.palette;
    final text = context.text;
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        itemCount: DeliveryFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.x1),
        itemBuilder: (context, i) {
          final f = DeliveryFilter.values[i];
          final selected = f == current;
          final count = all.where(f.accepts).length;
          return Semantics(
            selected: selected,
            button: true,
            child: Material(
              color: selected ? p.accentSubtle : p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: BorderSide(color: selected ? p.accentText.withValues(alpha: 0.35) : p.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => ref.read(deliveryFilterProvider.notifier).set(f),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1_5),
                  child: Row(
                    children: [
                      Text(
                        f.label,
                        style: text.labelMedium?.copyWith(
                          color: selected ? p.accentText : p.textSecondary,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('$count', style: text.labelMedium?.copyWith(color: selected ? p.accentText : p.textTertiary)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DeliveryList extends ConsumerWidget {
  const _DeliveryList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(filteredDeliveriesProvider).asData?.value ?? const [];
    if (list.isEmpty) {
      return const SliverToBoxAdapter(
        child: EmptyState(
          icon: Symbols.inbox,
          title: 'No hay paradas en este filtro',
          message: 'Elige otro filtro o desliza hacia abajo para actualizar la ruta.',
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      sliver: SliverList.separated(
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.x1),
        itemBuilder: (context, i) {
          final d = list[i];
          return DeliveryCard(delivery: d, onTap: () => context.push('/entrega/${d.id}'));
        },
      ),
    );
  }
}
