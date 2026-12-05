import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/ui/ui.dart';
import '../../domain/entities/route_summary.dart';

/// Avance del día: barra de 6 px en dos tramos (entregadas en salvia, incidencias en
/// terracota) sobre una pista gris, con el porcentaje a la derecha y el desglose debajo.
class RouteProgressCard extends StatelessWidget {
  const RouteProgressCard({super.key, required this.summary});

  final RouteSummary summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.tones;
    final text = context.text;
    final pct = (summary.progress * 100).round();
    final total = summary.total == 0 ? 1 : summary.total;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Avance de la ruta', style: text.labelMedium),
              const Spacer(),
              Text('$pct %', style: text.titleSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          const SizedBox(height: AppSpace.x1_5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    Container(color: p.surfaceSubtle),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      width: box.maxWidth * (summary.completed + summary.incidents) / total,
                      color: t.danger.solid,
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      width: box.maxWidth * summary.completed / total,
                      color: t.success.solid,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.x1_5),
          Text(
            summary.total == 0
                ? 'Todavía no tienes entregas asignadas para hoy.'
                : [
                    Fmt.count(summary.completed, 'entregada', 'entregadas'),
                    Fmt.count(summary.incidents, 'incidencia', 'incidencias'),
                    '${summary.pending} por visitar',
                  ].join('  ·  '),
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}
