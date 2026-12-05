import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Aviso dentro de la pantalla (error de ingreso, sin conexión, entrega cerrada).
/// Fondo pastel del tono, borde de 1 px, icono de 18 px y texto de 13/14 px en el tono oscuro.
class Notice extends StatelessWidget {
  const Notice({super.key, required this.message, required this.tone, this.icon, this.title});

  final String message;
  final Tone tone;
  final IconData? icon;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1_5, vertical: AppSpace.x1_5),
        decoration: BoxDecoration(
          color: tone.bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: tone.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: AppSize.iconSmall, color: tone.fg)),
              const SizedBox(width: AppSpace.x1),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) Text(title!, style: text.labelLarge?.copyWith(color: tone.fg, fontSize: 14)),
                  Text(message, style: text.bodySmall?.copyWith(color: tone.fg, fontSize: 14, height: 20 / 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
