import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

enum AppButtonVariant {
  /// Acción principal de la pantalla. Una sola por pantalla, en color de acento.
  primary,

  /// Acción alternativa: fondo de superficie y borde.
  secondary,

  /// Acción que cierra algo de forma negativa (incidencia, cerrar sesión): texto terracota con borde.
  destructive,

  /// Confirmación destructiva dentro de un diálogo u hoja: relleno terracota.
  destructiveFilled,

  /// Acción menor dentro de un bloque: solo texto.
  ghost,
}

/// Botón con etiqueta directa ("Confirmar entrega", no "Continuar"). 48 px de alto,
/// radio 8, icono opcional a la izquierda y estado de carga que conserva el ancho.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.compact = false,
  });

  const AppButton.secondary({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = true, this.compact = false})
      : variant = AppButtonVariant.secondary;

  const AppButton.destructive({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = true, this.compact = false})
      : variant = AppButtonVariant.destructive;

  const AppButton.ghost({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = false, this.compact = true})
      : variant = AppButtonVariant.ghost;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  /// Ocupa todo el ancho disponible.
  final bool expand;

  /// 40 px de alto, para acciones dentro de una tarjeta.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final danger = context.tones.danger;
    final height = compact ? AppSize.controlCompact : AppSize.control;

    final foreground = switch (variant) {
      AppButtonVariant.primary || AppButtonVariant.destructiveFilled => p.onAccent,
      AppButtonVariant.destructive => danger.fg,
      AppButtonVariant.secondary => p.textPrimary,
      AppButtonVariant.ghost => p.accentText,
    };

    final child = loading
        ? SizedBox(
            width: AppSize.iconSmall,
            height: AppSize.iconSmall,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: AppSize.iconSmall), const SizedBox(width: AppSpace.x1)],
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          );

    final action = loading ? null : onPressed;
    final size = WidgetStatePropertyAll(Size(expand ? double.infinity : 64, height));

    final Widget button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
          onPressed: action,
          style: ButtonStyle(minimumSize: size, backgroundColor: loading ? WidgetStatePropertyAll(p.accent) : null),
          child: child,
        ),
      AppButtonVariant.destructiveFilled => FilledButton(
          onPressed: action,
          style: ButtonStyle(
            minimumSize: size,
            backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) && !loading ? p.border : danger.solid),
            foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) && !loading ? p.textTertiary : p.onAccent),
          ),
          child: child,
        ),
      AppButtonVariant.secondary => OutlinedButton(onPressed: action, style: ButtonStyle(minimumSize: size), child: child),
      AppButtonVariant.destructive => OutlinedButton(
          onPressed: action,
          style: ButtonStyle(
            minimumSize: size,
            foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.textTertiary : danger.fg),
            side: WidgetStateProperty.resolveWith((s) => BorderSide(color: s.contains(WidgetState.disabled) ? p.border : danger.border)),
            overlayColor: WidgetStatePropertyAll(danger.fg.withValues(alpha: 0.06)),
          ),
          child: child,
        ),
      AppButtonVariant.ghost => TextButton(onPressed: action, style: ButtonStyle(minimumSize: size), child: child),
    };

    return Semantics(button: true, enabled: action != null, label: loading ? '$label, procesando' : null, child: button);
  }
}
