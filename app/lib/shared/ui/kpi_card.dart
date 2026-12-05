import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'app_badge.dart';
import 'app_card.dart';

/// Indicador del panel: etiqueta arriba (13/Medium, gris) y cifra abajo (28/SemiBold, tabular).
/// El estado se insinúa con un punto de 8 px junto a la etiqueta, no con cajas de color.
/// Tocarla filtra la lista; la activa lleva borde de acento.
class KpiCard extends StatelessWidget {
  const KpiCard({super.key, required this.label, required this.value, this.tone, this.selected = false, this.onTap});

  final String label;
  final int value;

  /// Tono del punto; null = sin punto (total).
  final Tone? tone;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return AppCard(
      onTap: onTap,
      selected: selected,
      semanticLabel: '$label: $value',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (tone != null) ...[StatusDot(color: tone!.solid), const SizedBox(width: AppSpace.x1)],
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelMedium)),
            ],
          ),
          const SizedBox(height: AppSpace.x1),
          // La cifra cambia con un fundido corto, sin contadores animados.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: Text('$value', key: ValueKey(value), style: text.displaySmall),
          ),
        ],
      ),
    );
  }
}
