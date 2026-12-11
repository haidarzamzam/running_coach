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

/// Radii from the GDG deck: generous rounded cards, pill buttons and tags.
abstract final class Radii {
  static const double card = 24;
  static const double control = 20;
  static const double tag = 999;
  static const double pill = 999;
}

/// Outline width of cards, chips and bubbles (1.5 pt in the GDG deck).
const double strokeWidth = 1.5;

/// Google's core colours and their pastels, as used in the GDG deck.
abstract final class GdgColors {
  static const blue = Color(0xFF4285F4);
  static const red = Color(0xFFEA4335);
  static const yellow = Color(0xFFFBBC04);
  static const green = Color(0xFF34A853);
  static const pink = Color(0xFFFF7DAF);
  static const grey = Color(0xFF9AA0A6);

  static const pastelBlue = Color(0xFFC3ECF6);
  static const pastelRed = Color(0xFFF8D8D8);
  static const pastelYellow = Color(0xFFFFE7A5);
  static const pastelGreen = Color(0xFFCCF6C5);
  static const pastelPink = Color(0xFFFFDCEA);
  static const offWhite = Color(0xFFF0F0F0);
  static const black = Color(0xFF1E1E1E);
}

/// Kind of workout. Every kind has a colour *and* a text label, so the
/// colour is never the only signal.
enum WorkoutKind {
  easy('EASY', GdgColors.green, GdgColors.pastelGreen),
  tempo('TEMPO', GdgColors.yellow, GdgColors.pastelYellow),
  interval('INTERVAL', GdgColors.red, GdgColors.pastelRed),
  long('LONG', GdgColors.blue, GdgColors.pastelBlue),
  racePace('RACE PACE', GdgColors.pink, GdgColors.pastelPink),
  rest('REST', GdgColors.grey, GdgColors.offWhite);

  const WorkoutKind(this.label, this.color, this.pastel);

  final String label;

  /// Core colour: bars and effort segments.
  final Color color;

  /// Pastel fill for the kind chip, always with black text.
  final Color pastel;

  Color get onColor => GdgColors.black;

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
    required this.stroke,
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

  /// Outline of cards, chips and bubbles: black on light, light on dark.
  final Color stroke;

  static const dark = RunColors(
    bg: Color(0xFF161616),
    surface: GdgColors.black,
    surfaceRaised: Color(0xFF2E2F33),
    ink: GdgColors.offWhite,
    muted: Color(0xFFBDC1C6),
    accent: Color(0xFF8AB4F8),
    onAccent: GdgColors.black,
    outline: Color(0xFF3C4043),
    danger: Color(0xFFF28B82),
    success: Color(0xFF81C995),
    stroke: Color(0xFF9AA0A6),
  );

  static const light = RunColors(
    bg: GdgColors.offWhite,
    surface: Color(0xFFFFFFFF),
    surfaceRaised: GdgColors.offWhite,
    ink: GdgColors.black,
    muted: Color(0xFF5F6368),
    accent: Color(0xFF1A73E8),
    onAccent: Color(0xFFFFFFFF),
    outline: Color(0xFFDADCE0),
    danger: Color(0xFFC5221F),
    success: Color(0xFF137333),
    stroke: GdgColors.black,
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
    Color? stroke,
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
      stroke: stroke ?? this.stroke,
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
      stroke: Color.lerp(stroke, other.stroke, t)!,
    );
  }
}

/// Type from the GDG deck: Google Sans for headlines and body, Roboto Mono
/// for small labels. Metric numbers use tabular figures so digits do not
/// jump while a timer runs.
abstract final class RunText {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle metric(double size, {Color? color}) =>
      GoogleFonts.googleSans(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.0,
        color: color,
        fontFeatures: _tabular,
      );

  static TextStyle metricUnit(double size, {Color? color}) =>
      GoogleFonts.googleSans(
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.0,
        color: color,
        fontFeatures: _tabular,
      );

  /// Small uppercase labels for workout kind chips only.
  static TextStyle label({Color? color}) => GoogleFonts.robotoMono(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: color,
  );

  /// Quiet sentence-case label above a group, e.g. "Catatan pelatih".
  static TextStyle caption({Color? color}) => GoogleFonts.robotoMono(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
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
  // apply the Google Sans family to Flutter's own TextTheme instead.
  final inter = base.textTheme.apply(
    fontFamily: GoogleFonts.googleSans().fontFamily,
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
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
    ),
    titleLarge: inter.titleLarge?.copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
    titleMedium: inter.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: inter.titleSmall?.copyWith(
      fontSize: 16,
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
      fontSize: 15,
      fontWeight: FontWeight.w500,
    ),
  );

  const control = StadiumBorder();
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
        side: BorderSide(color: c.stroke, width: strokeWidth),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.ink,
        foregroundColor: c.surface,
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
        side: BorderSide(color: c.stroke, width: strokeWidth),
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
      side: BorderSide(color: c.stroke, width: 1),
      shape: const StadiumBorder(),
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
        borderRadius: BorderRadius.circular(Radii.control + 4),
        borderSide: BorderSide(color: c.stroke, width: strokeWidth),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control + 4),
        borderSide: BorderSide(color: c.stroke, width: strokeWidth),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control + 4),
        borderSide: BorderSide(color: c.outline, width: strokeWidth),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control + 4),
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
