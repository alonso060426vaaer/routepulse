import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================================
// RoutePulse Pro · Sistema de diseño
//
// Principios: fondos neutros, UN solo color de acento (azul pizarra) reservado a la
// acción principal y a lo activo; los estados usan tonos apagados con fondo pastel;
// la jerarquía la dan el peso y el tamaño del texto, no cajas ni colores.
// Superficies planas con borde de 1 px, sin sombras. Grilla de 8 pt.
// Guía completa: DISENO.md
// ============================================================================

/// Espaciado en grilla de 8 pt. Los medios pasos (4 y 12) son solo para ajustes
/// dentro de un componente (icono-texto, filas de tarjeta), nunca entre bloques.
abstract final class AppSpace {
  static const double x0_5 = 4;
  static const double x1 = 8;
  static const double x1_5 = 12;
  static const double x2 = 16;
  static const double x3 = 24;
  static const double x4 = 32;
  static const double x5 = 40;
  static const double x6 = 48;

  /// Margen lateral de las pantallas operativas (ruta, detalle).
  static const double screen = 16;

  /// Margen lateral de pantallas de un solo bloque (ingreso).
  static const double screenWide = 24;
}

abstract final class AppRadius {
  /// Badges y elementos pequeños.
  static const double sm = 6;

  /// Botones, campos, chips de filtro.
  static const double md = 8;

  /// Tarjetas, hojas inferiores y diálogos.
  static const double lg = 12;
}

abstract final class AppSize {
  /// Alto de botones y campos: el mínimo táctil cómodo con guantes o en movimiento.
  static const double control = 48;
  static const double controlCompact = 40;
  static const double icon = 22;
  static const double iconSmall = 18;
  static const double border = 1;
  static const double focusBorder = 1.5;

  /// Grosor de trazo de los iconos (Material Symbols, eje "wght"): 300 ≈ 1,5 px a 24 px.
  static const double iconWeight = 300;
}

/// Colores de superficie, texto y acento. Se leen con `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentSubtle,
    required this.accentText,
    required this.scrim,
  });

  /// Fondo de pantalla.
  final Color background;

  /// Tarjetas, barras, campos.
  final Color surface;

  /// Zonas secundarias dentro de una superficie (fila presionada, pista de progreso).
  final Color surfaceSubtle;

  /// Bordes de tarjetas y divisores (1 px).
  final Color border;

  /// Bordes de controles: campos y botones secundarios.
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;

  /// Metadatos, pistas, iconos inactivos. Cumple 4,5:1 sobre `surface`.
  final Color textTertiary;

  /// Acento corporativo: solo botón primario y elemento activo.
  final Color accent;
  final Color onAccent;

  /// Fondo de un elemento activo (pestaña, filtro elegido).
  final Color accentSubtle;

  /// Texto, icono o borde de un elemento activo y del foco.
  final Color accentText;

  /// Velo detrás de diálogos y hojas.
  final Color scrim;

  static const light = AppPalette(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF1F5F9),
    border: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textTertiary: Color(0xFF64748B),
    accent: Color(0xFF1E3A8A),
    onAccent: Color(0xFFFFFFFF),
    accentSubtle: Color(0xFFEBF0F8),
    accentText: Color(0xFF1E3A8A),
    scrim: Color(0x660F172A),
  );

  /// Modo oscuro en carbón azulado: nunca negro puro.
  static const dark = AppPalette(
    background: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    surfaceSubtle: Color(0xFF172133),
    border: Color(0xFF334155),
    borderStrong: Color(0xFF475569),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFCBD5E1),
    textTertiary: Color(0xFF94A3B8),
    // Un paso más claro que el claro para que el botón se distinga del fondo (3,2:1) con texto blanco (5,5:1).
    accent: Color(0xFF4263C2),
    onAccent: Color(0xFFFFFFFF),
    accentSubtle: Color(0xFF253556),
    accentText: Color(0xFF9DB2EA),
    scrim: Color(0x99020617),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceSubtle: l(surfaceSubtle, other.surfaceSubtle),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentSubtle: l(accentSubtle, other.accentSubtle),
      accentText: l(accentText, other.accentText),
      scrim: l(scrim, other.scrim),
    );
  }
}

/// Un tono semántico: texto de alto contraste sobre fondo pastel, con borde y un color
/// sólido para puntos y barras. Ej.: `context.tones.success.fg`.
@immutable
class Tone {
  const Tone({required this.fg, required this.bg, required this.border, required this.solid});

  /// Texto e icono (≥ 4,5:1 sobre `bg` y sobre la superficie).
  final Color fg;

  /// Fondo pastel del badge o aviso.
  final Color bg;
  final Color border;

  /// Puntos de estado y segmentos de barra.
  final Color solid;

  static Tone lerp(Tone a, Tone b, double t) => Tone(
        fg: Color.lerp(a.fg, b.fg, t)!,
        bg: Color.lerp(a.bg, b.bg, t)!,
        border: Color.lerp(a.border, b.border, t)!,
        solid: Color.lerp(a.solid, b.solid, t)!,
      );
}

/// Colores de estado: verde salvia, ámbar suave, rojo terracota, azul acero y neutro.
@immutable
class AppTones extends ThemeExtension<AppTones> {
  const AppTones({required this.success, required this.warning, required this.danger, required this.info, required this.neutral});

  final Tone success;
  final Tone warning;
  final Tone danger;
  final Tone info;
  final Tone neutral;

  static const light = AppTones(
    success: Tone(fg: Color(0xFF2F6B4F), bg: Color(0xFFEEF6F1), border: Color(0xFFCFE5D8), solid: Color(0xFF4E8A6B)),
    warning: Tone(fg: Color(0xFF8A5A12), bg: Color(0xFFFBF4E6), border: Color(0xFFF0DDB5), solid: Color(0xFFC08A2E)),
    danger: Tone(fg: Color(0xFF9C3D2A), bg: Color(0xFFFBEFEC), border: Color(0xFFF1D2CA), solid: Color(0xFFB5513B)),
    info: Tone(fg: Color(0xFF33557F), bg: Color(0xFFEEF3F8), border: Color(0xFFD3DFEC), solid: Color(0xFF5B7BA3)),
    neutral: Tone(fg: Color(0xFF475569), bg: Color(0xFFF1F5F9), border: Color(0xFFE2E8F0), solid: Color(0xFF94A3B8)),
  );

  static const dark = AppTones(
    success: Tone(fg: Color(0xFF8FC9A8), bg: Color(0xFF1B3329), border: Color(0xFF2A4A3B), solid: Color(0xFF6BAF8A)),
    warning: Tone(fg: Color(0xFFE6BD72), bg: Color(0xFF352B17), border: Color(0xFF4E3F20), solid: Color(0xFFD19E45)),
    danger: Tone(fg: Color(0xFFEBA08F), bg: Color(0xFF3A2220), border: Color(0xFF56322C), solid: Color(0xFFD9765F)),
    info: Tone(fg: Color(0xFFA9C0E0), bg: Color(0xFF1F2D44), border: Color(0xFF2E4263), solid: Color(0xFF7D9CC6)),
    neutral: Tone(fg: Color(0xFFCBD5E1), bg: Color(0xFF263244), border: Color(0xFF334155), solid: Color(0xFF94A3B8)),
  );

  @override
  AppTones copyWith() => this;

  @override
  AppTones lerp(ThemeExtension<AppTones>? other, double t) {
    if (other is! AppTones) return this;
    return AppTones(
      success: Tone.lerp(success, other.success, t),
      warning: Tone.lerp(warning, other.warning, t),
      danger: Tone.lerp(danger, other.danger, t),
      info: Tone.lerp(info, other.info, t),
      neutral: Tone.lerp(neutral, other.neutral, t),
    );
  }
}

abstract final class AppTheme {
  static ThemeData light() => _build(AppPalette.light, AppTones.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, AppTones.dark, Brightness.dark);

  /// Escala tipográfica. Fuente del sistema: SF Pro en iOS, Roboto en Android y web
  /// (para usar Inter basta agregar la fuente en pubspec y `fontFamily: 'Inter'`).
  /// Tamaño / interlineado · peso. Las cifras usan dígitos tabulares para que no "bailen".
  static TextTheme textTheme(AppPalette p) {
    const tabular = [FontFeature.tabularFigures()];
    TextStyle s(double size, double line, FontWeight w, Color c, {double ls = 0, List<FontFeature>? ff}) =>
        TextStyle(fontSize: size, height: line / size, fontWeight: w, color: c, letterSpacing: ls, fontFeatures: ff);
    return TextTheme(
      displaySmall: s(28, 34, FontWeight.w600, p.textPrimary, ls: -0.6, ff: tabular), // cifras de KPI
      headlineSmall: s(24, 32, FontWeight.w600, p.textPrimary, ls: -0.4), // título de ingreso
      titleLarge: s(20, 28, FontWeight.w600, p.textPrimary, ls: -0.3), // título de pantalla
      titleMedium: s(17, 24, FontWeight.w600, p.textPrimary, ls: -0.2), // título de tarjeta, barra superior
      titleSmall: s(15, 20, FontWeight.w600, p.textPrimary), // encabezado de sección, nombre en lista
      bodyLarge: s(16, 24, FontWeight.w400, p.textPrimary), // texto dentro de campos
      bodyMedium: s(15, 22, FontWeight.w400, p.textPrimary), // texto corrido
      bodySmall: s(13, 18, FontWeight.w400, p.textSecondary, ff: tabular), // metadatos
      labelLarge: s(15, 20, FontWeight.w600, p.textPrimary), // botones
      labelMedium: s(13, 18, FontWeight.w500, p.textSecondary), // etiquetas de campo y de KPI
      labelSmall: s(12, 16, FontWeight.w500, p.textSecondary, ls: 0.1), // badges, pestañas
    );
  }

  static ThemeData _build(AppPalette p, AppTones t, Brightness brightness) {
    final text = textTheme(p);
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.accentSubtle,
      onPrimaryContainer: p.accentText,
      secondary: p.textSecondary,
      onSecondary: p.surface,
      secondaryContainer: p.surfaceSubtle,
      onSecondaryContainer: p.textPrimary,
      tertiary: p.textSecondary,
      onTertiary: p.surface,
      error: t.danger.fg,
      onError: p.surface,
      errorContainer: t.danger.bg,
      onErrorContainer: t.danger.fg,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.background,
      surfaceContainer: p.surfaceSubtle,
      surfaceContainerHigh: p.surfaceSubtle,
      surfaceContainerHighest: p.border,
      outline: p.borderStrong,
      outlineVariant: p.border,
      shadow: Colors.transparent,
      scrim: p.scrim,
      inverseSurface: p.textPrimary,
      onInverseSurface: p.background,
      inversePrimary: p.accentText,
      surfaceTint: Colors.transparent,
    );

    OutlineInputBorder field(Color color, [double width = AppSize.border]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );
    final control = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
    final panel = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      side: BorderSide(color: p.border),
    );
    const iconWeight = AppSize.iconWeight;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.border,
      splashFactory: InkRipple.splashFactory,
      splashColor: p.textPrimary.withValues(alpha: 0.06),
      highlightColor: p.textPrimary.withValues(alpha: 0.04),
      hoverColor: p.textPrimary.withValues(alpha: 0.03),
      focusColor: p.accentText.withValues(alpha: 0.12),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: <ThemeExtension<dynamic>>[p, t],
      iconTheme: IconThemeData(color: p.textSecondary, size: AppSize.icon, weight: iconWeight, opticalSize: 24),
      // Transiciones cortas y sin rebote; en iOS y macOS, el deslizamiento nativo.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpace.screen,
        toolbarHeight: 56,
        titleTextStyle: text.titleMedium,
        iconTheme: IconThemeData(color: p.textPrimary, size: AppSize.icon, weight: iconWeight),
        actionsIconTheme: IconThemeData(color: p.textSecondary, size: AppSize.icon, weight: iconWeight),
        systemOverlayStyle: brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(color: p.surface, surfaceTintColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero, shape: panel),
      dividerTheme: DividerThemeData(color: p.border, thickness: AppSize.border, space: AppSize.border),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        // Sin gris al pasar el mouse (en web parecía deshabilitado); el foco ya marca el borde.
        hoverColor: Colors.transparent,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.x1_5, vertical: 12),
        hintStyle: text.bodyLarge?.copyWith(color: p.textTertiary),
        helperStyle: text.bodySmall?.copyWith(color: p.textTertiary),
        errorStyle: text.bodySmall?.copyWith(color: t.danger.fg),
        prefixIconColor: p.textTertiary,
        suffixIconColor: p.textSecondary,
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        counterStyle: text.bodySmall?.copyWith(color: p.textTertiary),
        border: field(p.borderStrong),
        enabledBorder: field(p.borderStrong),
        disabledBorder: field(p.border),
        focusedBorder: field(p.accentText, AppSize.focusBorder),
        errorBorder: field(t.danger.fg),
        focusedErrorBorder: field(t.danger.fg, AppSize.focusBorder),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(64, AppSize.control)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.x3)),
          shape: WidgetStatePropertyAll(control),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          iconSize: const WidgetStatePropertyAll(AppSize.iconSmall),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.border : p.accent),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.textTertiary : p.onAccent),
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed) ? p.onAccent.withValues(alpha: 0.12) : p.onAccent.withValues(alpha: 0.06),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(64, AppSize.control)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.x2)),
          shape: WidgetStatePropertyAll(control),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          iconSize: const WidgetStatePropertyAll(AppSize.iconSmall),
          backgroundColor: WidgetStatePropertyAll(p.surface),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.textTertiary : p.textPrimary),
          side: WidgetStateProperty.resolveWith((s) => BorderSide(color: s.contains(WidgetState.disabled) ? p.border : p.borderStrong)),
          overlayColor: WidgetStatePropertyAll(p.textPrimary.withValues(alpha: 0.05)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, AppSize.controlCompact)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.x1_5)),
          shape: WidgetStatePropertyAll(control),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          iconSize: const WidgetStatePropertyAll(AppSize.iconSmall),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.textTertiary : p.accentText),
          overlayColor: WidgetStatePropertyAll(p.accentText.withValues(alpha: 0.08)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.border : p.textSecondary),
          shape: WidgetStatePropertyAll(control),
          overlayColor: WidgetStatePropertyAll(p.textPrimary.withValues(alpha: 0.06)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.accentSubtle,
        side: BorderSide(color: p.border),
        shape: control,
        labelStyle: text.labelMedium,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.x0_5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        indicatorColor: p.accentSubtle,
        indicatorShape: control,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? text.labelSmall!.copyWith(color: p.accentText, fontWeight: FontWeight.w600)
              : text.labelSmall!.copyWith(color: p.textTertiary),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            weight: s.contains(WidgetState.selected) ? 400 : iconWeight,
            color: s.contains(WidgetState.selected) ? p.accentText : p.textTertiary,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accentText,
        linearTrackColor: p.surfaceSubtle,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.textPrimary,
        contentTextStyle: text.bodyMedium?.copyWith(color: p.background),
        actionTextColor: p.background,
        elevation: 0,
        shape: control,
        insetPadding: const EdgeInsets.all(AppSpace.screen),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: panel,
        barrierColor: p.scrim,
        titleTextStyle: text.titleMedium,
        contentTextStyle: text.bodyMedium?.copyWith(color: p.textSecondary),
        actionsPadding: const EdgeInsets.fromLTRB(AppSpace.x3, 0, AppSpace.x3, AppSpace.x2),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: p.scrim,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: p.borderStrong,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg))),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.x2),
        minVerticalPadding: AppSpace.x1_5,
        iconColor: p.textSecondary,
        titleTextStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodySmall,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.accent : p.borderStrong),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: const WidgetStatePropertyAll(null),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(control),
          minimumSize: const WidgetStatePropertyAll(Size(0, AppSize.controlCompact)),
          textStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
          side: WidgetStatePropertyAll(BorderSide(color: p.borderStrong)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.accentSubtle : p.surface),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.accentText : p.textSecondary),
          iconSize: const WidgetStatePropertyAll(AppSize.iconSmall),
        ),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: p.textPrimary,
        textColor: p.surface,
        textStyle: text.labelSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 11),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: p.textPrimary, borderRadius: BorderRadius.circular(AppRadius.sm)),
        textStyle: text.labelSmall?.copyWith(color: p.background),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.accentText : p.borderStrong),
      ),
    );
  }
}

extension AppThemeX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
  AppTones get tones => Theme.of(this).extension<AppTones>() ?? AppTones.light;
  TextTheme get text => Theme.of(this).textTheme;
}
