import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Etiqueta de estado: fondo pastel, borde del mismo tono, texto oscuro del tono.
/// 24 px de alto, radio 6, punto de 6 px opcional. Sin iconos: el color y la palabra bastan.
class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.label, required this.tone, this.dot = true});

  final String label;
  final Tone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1),
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: tone.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[StatusDot(color: tone.solid, size: 6), const SizedBox(width: 6)],
          Text(label, style: context.text.labelSmall?.copyWith(color: tone.fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Punto de estado (KPI, sincronización, badges).
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}
