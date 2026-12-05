import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Título de un bloque: 15/SemiBold, con un dato o acción a la derecha (conteo, "Borrar").
/// En minúsculas normales: nada de mayúsculas espaciadas decorativas.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing, this.count});

  final String title;
  final Widget? trailing;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Semantics(
      header: true,
      child: SizedBox(
        height: 32,
        child: Row(
          children: [
            Text(title, style: text.titleSmall),
            if (count != null) ...[
              const SizedBox(width: AppSpace.x1),
              Text('$count', style: text.titleSmall?.copyWith(color: context.palette.textTertiary, fontWeight: FontWeight.w500)),
            ],
            const Spacer(),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Par etiqueta / valor para fichas de detalle (Dirección, Referencia, Horario…).
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value, this.emphasis = false, this.trailing});

  final String label;
  final String value;

  /// Valor en 17/SemiBold (montos).
  final bool emphasis;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.labelMedium?.copyWith(color: context.palette.textTertiary)),
              const SizedBox(height: 2),
              Text(value, style: emphasis ? text.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]) : text.bodyMedium),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
