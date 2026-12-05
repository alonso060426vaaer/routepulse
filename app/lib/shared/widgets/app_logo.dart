import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_theme.dart';

/// Marca: cuadro de 32 px en el color de acento con el icono de ruta en blanco,
/// y el nombre en 17/SemiBold ("Pro" en gris). Sin degradados ni lemas.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32, this.showName = true});

  final double size;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(size / 4)),
      child: Icon(Symbols.route, color: p.onAccent, size: size * 0.6, weight: 400),
    );
    if (!showName) return Semantics(label: 'RoutePulse Pro', child: mark);
    final style = context.text.titleMedium;
    return Semantics(
      label: 'RoutePulse Pro',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(width: AppSpace.x1_5),
          Text.rich(
            TextSpan(text: 'RoutePulse', children: [
              TextSpan(text: ' Pro', style: style?.copyWith(color: p.textTertiary, fontWeight: FontWeight.w500)),
            ]),
            style: style,
          ),
        ],
      ),
    );
  }
}
