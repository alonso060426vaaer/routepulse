import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/ui/ui.dart';
import '../../domain/entities/delivery.dart';
import 'status_badge.dart';

/// Fila de la lista de paradas. Jerarquía solo con texto:
///   [n]  Cliente (15/SemiBold) ........ [Estado]
///        Dirección (14, gris)
///        09:00 – 11:00 · RP-001001 · Cobrar S/ 150,50 (13, gris claro)
class DeliveryCard extends StatelessWidget {
  const DeliveryCard({super.key, required this.delivery, required this.onTap});

  final Delivery delivery;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    final d = delivery;
    final meta = [
      Fmt.timeWindow(d.windowStart, d.windowEnd),
      d.trackingCode,
      if (d.codAmount != null && d.codAmount! > 0) 'Cobrar ${Fmt.money(d.codAmount!)}',
    ].join('  ·  ');

    return AppCard(
      onTap: onTap,
      semanticLabel: 'Parada ${d.sequence}, ${d.customer.name}, ${d.status.label}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Sequence(number: d.sequence, done: d.status.isClosed),
          const SizedBox(width: AppSpace.x1_5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(d.customer.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall)),
                    const SizedBox(width: AppSpace.x1),
                    StatusBadge(status: d.status, pendingSync: d.pendingSync),
                  ],
                ),
                const SizedBox(height: AppSpace.x0_5),
                Text(d.address.full, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyMedium?.copyWith(fontSize: 14, color: p.textSecondary)),
                const SizedBox(height: AppSpace.x0_5),
                Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: p.textTertiary)),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x0_5),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Symbols.chevron_right, size: 20, color: p.textTertiary),
          ),
        ],
      ),
    );
  }
}

/// Número de parada en un círculo con borde (relleno neutro cuando ya está cerrada).
class _Sequence extends StatelessWidget {
  const _Sequence({required this.number, required this.done});
  final int number;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? p.surfaceSubtle : p.surface,
        border: Border.all(color: p.borderStrong),
      ),
      child: Text('$number', style: context.text.labelSmall?.copyWith(color: p.textSecondary, fontWeight: FontWeight.w600)),
    );
  }
}
