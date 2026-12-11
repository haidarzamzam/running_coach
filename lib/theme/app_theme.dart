import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Spacing grid: multiples of 8.
abstract final class Gap {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
}

/// Three radii only: cards, controls (buttons, inputs) and small tags.
abstract final class Radii {
  static const double card = 16;
  static const double control = 12;
  static const double tag = 6;
  static const double pill = 999;
}

/// Kind of workout. Every kind has a colour *and* a text label, so the
/// colour is never the only signal.
enum WorkoutKind {
  easy('EASY', Color(0xFF3CCB7F), Color(0xFF0F1113)),
  tempo('TEMPO', Color(0xFFF5B93E), Color(0xFF0F1113)),
  interval('INTERVAL', Color(0xFFFF5D5D), Color(0xFF0F1113)),
  long('LONG', Color(0xFF5AA9FF), Color(0xFF0F1113)),
  racePace('RACE PACE', Color(0xFFF5B93E), Color(0xFF0F1113)),
  rest('REST', Color(0xFF6B7178), Color(0xFFFFFFFF));

  const WorkoutKind(this.label, this.color, this.onColor);

  final String label;
  final Color color;
  final Color onColor;

  bool get isHard =>
      this == WorkoutKind.tempo ||
      this == WorkoutKind.interval ||
      this == WorkoutKind.racePace;

  /// Lenient parser for free text coming from the model (before-secure mode).
  static WorkoutKind parse(String? raw) {
    final v = (raw ?? '').toLowerCase();
    if (v.contains('interval')) return WorkoutKind.interval;
    if (v.contains('tempo')) return WorkoutKind.tempo;
    if (v.contains('race')) return WorkoutKind.racePace;
    if (v.contains('long')) return WorkoutKind.long;
    if (v.contains('rest') || v.contains('istirahat') || v.contains('libur')) {
      return WorkoutKind.rest;
    }
    return WorkoutKind.easy;
  }
}

/// App colour tokens, exposed as a theme extension.
@immutable
class RunColors extends ThemeExtension<RunColors> {
  const RunColors({
    required this.bg,
    required this.surface,
    required this.surfaceRaised,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.outline,
    required this.danger,
    required this.success,
  });

  final Color bg;
  final Color surface;
  final Color surfaceRaised;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color outline;
  final Color danger;
  final Color success;

  static const dark = RunColors(
    bg: Color(0xFF0F1113),
    surface: Color(0xFF1A1D21),
    surfaceRaised: Color(0xFF23272C),
    ink: Color(0xFFF2F2EE),
    muted: Color(0xFFA3A8AE),
    accent: Color(0xFF3D7BFF),
    onAccent: Color(0xFFFFFFFF),
    outline: Color(0xFF30353B),
    danger: Color(0xFFFF6B6B),
    success: Color(0xFF3CCB7F),
  );

  static const light = RunColors(
    bg: Color(0xFFF7F7F5),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF0F0ED),
    ink: Color(0xFF15171A),
    muted: Color(0xFF5E636A),
    accent: Color(0xFF2559E0),
    onAccent: Color(0xFFFFFFFF),
    outline: Color(0xFFE4E4E0),
    danger: Color(0xFFC62828),
    success: Color(0xFF1B7F4B),
  );

  static RunColors of(BuildContext context) =>
      Theme.of(context).extension<RunColors>()!;

  @override
  RunColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceRaised,
    Color? ink,
    Color? muted,
    Color? accent,
    Color? onAccent,
    Color? outline,
    Color? danger,
    Color? success,
  }) {
    return RunColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      outline: outline ?? this.outline,
      danger: danger ?? this.danger,
      success: success ?? this.success,
    );
  }

  @override
  RunColors lerp(RunColors? other, double t) {
    if (other == null) return this;
    return RunColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
    );
  }
}

/// Type scale 48/32/22/16/14. Metric numbers use Barlow Condensed with
/// tabular figures so digits do not jump while a timer runs.
abstract final class RunText {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle metric(double size, {Color? color}) =>
      GoogleFonts.barlowCondensed(
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.0,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle metricUnit(double size, {Color? color}) =>
      GoogleFonts.barlowCondensed(
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.0,
        color: color,
        fontFeatures: _tabular,
      );

  /// Small uppercase labels for workout kind chips only.
  static TextStyle label({Color? color}) => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: color,
  );

  /// Quiet sentence-case label above a group, e.g. "Catatan pelatih".
  static TextStyle caption({Color? color}) => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: color,
  );
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? RunColors.dark : RunColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.accent,
    onSecondary: c.onAccent,
    error: c.danger,
    onError: Colors.white,
    surface: c.surface,
    onSurface: c.ink,
    onSurfaceVariant: c.muted,
    surfaceContainerHighest: c.surfaceRaised,
    surfaceContainerHigh: c.surfaceRaised,
    surfaceContainer: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainerLowest: c.bg,
    outline: c.outline,
    outlineVariant: c.outline,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
  );
  // google_fonts 9 builds its TextTheme helpers on package:material_ui, so
  // apply the Inter family to Flutter's own TextTheme instead.
  final inter = base.textTheme.apply(
    fontFamily: GoogleFonts.inter().fontFamily,
    bodyColor: c.ink,
    displayColor: c.ink,
  );
  final text = inter.copyWith(
    displaySmall: inter.displaySmall?.copyWith(
      fontSize: 48,
      fontWeight: FontWeight.w600,
    ),
    headlineMedium: inter.headlineMedium?.copyWith(
      fontSize: 32,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
    ),
    titleLarge: inter.titleLarge?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: inter.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: inter.titleSmall?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: inter.bodyLarge?.copyWith(fontSize: 16, height: 1.4),
    bodyMedium: inter.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
    bodySmall: inter.bodySmall?.copyWith(
      fontSize: 13,
      height: 1.4,
      color: c.muted,
    ),
    labelLarge: inter.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );

  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Radii.control),
  );
  const minTarget = Size(48, 48);

  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    textTheme: text,
    extensions: [c],
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: c.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        minimumSize: minTarget,
        padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: 14),
        shape: control,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        minimumSize: minTarget,
        padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: 14),
        side: BorderSide(color: c.outline, width: 1.5),
        shape: control,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accent,
        minimumSize: minTarget,
        shape: control,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: minTarget),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surface,
      side: BorderSide(color: c.outline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tag + 2),
      ),
      labelStyle: text.bodyMedium?.copyWith(color: c.ink),
      padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      hintStyle: text.bodyLarge?.copyWith(color: c.muted),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Gap.m + 4,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: c.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: c.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: c.accent, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.accent.withValues(alpha: 0.18),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.bg,
      indicatorColor: c.accent.withValues(alpha: 0.18),
      selectedLabelTextStyle: text.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: c.ink,
      ),
      unselectedLabelTextStyle: text.labelMedium?.copyWith(color: c.muted),
    ),
    dividerTheme: DividerThemeData(color: c.outline, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: c.bg),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.onAccent : c.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.accent : c.surfaceRaised,
      ),
    ),
    focusColor: c.accent.withValues(alpha: 0.24),
    hoverColor: c.ink.withValues(alpha: 0.05),
  );
}
