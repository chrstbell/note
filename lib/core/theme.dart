import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/gen/app_localizations.dart';

/// Semantic colors that are not covered by Material's [ColorScheme].
@immutable
class NoteColors extends ThemeExtension<NoteColors> {
  const NoteColors({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.border,
    required this.lime,
    required this.onLime,
    required this.blue,
    required this.onBlue,
    required this.blueInk,
    required this.blueSoft,
    required this.onInk,
    required this.danger,
    required this.dangerSoft,
    required this.shadow,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color muted;
  final Color border;
  final Color lime;
  final Color onLime;
  final Color blue;
  final Color onBlue;

  /// Blue that stays readable as an icon/text colour on light surfaces.
  final Color blueInk;
  final Color blueSoft;
  final Color onInk;
  final Color danger;
  final Color dangerSoft;
  final Color shadow;

  /// Light theme follows the blue/lime study-app moodboard: cool blue-white
  /// canvas, white cards, sky-blue primary actions and lime accents.
  static const light = NoteColors(
    canvas: Color(0xFFF1F5FD),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE3ECFB),
    ink: Color(0xFF141B34),
    muted: Color(0xFF5A6680),
    border: Color(0xFFD7E1F5),
    lime: Color(0xFFC6F16D),
    onLime: Color(0xFF141B34),
    blue: Color(0xFF4DB3F7),
    onBlue: Color(0xFF10203A),
    blueInk: Color(0xFF1B5FA3),
    blueSoft: Color(0xFFDCEBFF),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFFBD2C2C),
    dangerSoft: Color(0xFFFBE4E2),
    shadow: Color(0x1F2B4C8C),
  );

  static const dark = NoteColors(
    canvas: Color(0xFF0A1020),
    surface: Color(0xFF121A2E),
    surfaceAlt: Color(0xFF1B2844),
    ink: Color(0xFFF3F6FF),
    muted: Color(0xFF93A1C4),
    border: Color(0xFF2A3A5E),
    lime: Color(0xFFC6F16D),
    onLime: Color(0xFF141B34),
    blue: Color(0xFF5BB3F5),
    onBlue: Color(0xFF081428),
    blueInk: Color(0xFF5BB3F5),
    blueSoft: Color(0xFF1E3358),
    onInk: Color(0xFF0A1020),
    danger: Color(0xFFFF8585),
    dangerSoft: Color(0xFF3A2329),
    shadow: Color(0x66000000),
  );

  @override
  NoteColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? ink,
    Color? muted,
    Color? border,
    Color? lime,
    Color? onLime,
    Color? blue,
    Color? onBlue,
    Color? blueInk,
    Color? blueSoft,
    Color? onInk,
    Color? danger,
    Color? dangerSoft,
    Color? shadow,
  }) {
    return NoteColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      lime: lime ?? this.lime,
      onLime: onLime ?? this.onLime,
      blue: blue ?? this.blue,
      onBlue: onBlue ?? this.onBlue,
      blueInk: blueInk ?? this.blueInk,
      blueSoft: blueSoft ?? this.blueSoft,
      onInk: onInk ?? this.onInk,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  NoteColors lerp(ThemeExtension<NoteColors>? other, double t) {
    if (other is! NoteColors) return this;
    return NoteColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      lime: Color.lerp(lime, other.lime, t)!,
      onLime: Color.lerp(onLime, other.onLime, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      onBlue: Color.lerp(onBlue, other.onBlue, t)!,
      blueInk: Color.lerp(blueInk, other.blueInk, t)!,
      blueSoft: Color.lerp(blueSoft, other.blueSoft, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

const _noteLight = <String, Color>{
  'default': Color(0xFFFFFFFF),
  'lime': Color(0xFFE4F6B8),
  'yellow': Color(0xFFFBF0BE),
  'peach': Color(0xFFFCE1D0),
  'pink': Color(0xFFFADDE8),
  'sky': Color(0xFFD8E5FF),
  'lavender': Color(0xFFE6E1FC),
  'mint': Color(0xFFD6F2E6),
};

const _noteDark = <String, Color>{
  'default': Color(0xFF121A2E),
  'lime': Color(0xFF26341C),
  'yellow': Color(0xFF36301C),
  'peach': Color(0xFF382820),
  'pink': Color(0xFF36232C),
  'sky': Color(0xFF1E304F),
  'lavender': Color(0xFF2B2742),
  'mint': Color(0xFF1F3429),
};

const _accents = <String, Color>{
  'lime': Color(0xFFA6D84A),
  'yellow': Color(0xFFE2B93B),
  'peach': Color(0xFFE99463),
  'pink': Color(0xFFE37C9A),
  'sky': Color(0xFF4DB3F7),
  'lavender': Color(0xFF8B7CF6),
  'mint': Color(0xFF55B98C),
};

/// Card color for a note/folder key in the given brightness.
Color noteColorFor(String key, Brightness brightness) {
  final normalized = _noteLight.containsKey(key) ? key : 'default';
  return brightness == Brightness.dark
      ? _noteDark[normalized]!
      : _noteLight[normalized]!;
}

/// Saturated-ish accent for dots, icons and label chips.
Color accentColorFor(String key) => _accents[key] ?? _accents['lime']!;

/// Surface color for a label chip on top of [background].
Color chipColorForLabel(String key, bool isDark) {
  final accent = accentColorFor(key);
  return isDark
      ? Color.alphaBlend(
          accent.withValues(alpha: 0.22),
          NoteColors.dark.surface,
        )
      : Color.alphaBlend(accent.withValues(alpha: 0.22), Colors.white);
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final nc = isDark ? NoteColors.dark : NoteColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: nc.blue,
    onPrimary: nc.onBlue,
    secondary: nc.lime,
    onSecondary: nc.onLime,
    error: nc.danger,
    onError: isDark ? const Color(0xFF2A0E0E) : Colors.white,
    surface: nc.surface,
    onSurface: nc.ink,
    surfaceContainerHighest: nc.surfaceAlt,
    onSurfaceVariant: nc.muted,
    outline: nc.border,
    outlineVariant: nc.border,
    shadow: nc.shadow,
    scrim: Colors.black,
    inverseSurface: nc.ink,
    onInverseSurface: nc.onInk,
  );

  const family = 'PlusJakartaSans';
  final baseText = Typography.material2021(platform: TargetPlatform.android)
      .black;
  TextStyle t(
    TextStyle? s,
    double size,
    FontWeight weight, {
    double height = 1.35,
    double spacing = 0,
  }) => (s ?? const TextStyle()).copyWith(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: nc.ink,
  );

  final textTheme = baseText.copyWith(
    displayLarge: t(
      baseText.displayLarge,
      40,
      FontWeight.w800,
      height: 1.1,
      spacing: -0.8,
    ),
    displayMedium: t(
      baseText.displayMedium,
      34,
      FontWeight.w800,
      height: 1.12,
      spacing: -0.6,
    ),
    displaySmall: t(
      baseText.displaySmall,
      30,
      FontWeight.w800,
      height: 1.15,
      spacing: -0.4,
    ),
    headlineLarge: t(
      baseText.headlineLarge,
      28,
      FontWeight.w800,
      height: 1.18,
      spacing: -0.3,
    ),
    headlineMedium: t(
      baseText.headlineMedium,
      24,
      FontWeight.w800,
      height: 1.2,
      spacing: -0.2,
    ),
    headlineSmall: t(baseText.headlineSmall, 21, FontWeight.w700, height: 1.25),
    titleLarge: t(baseText.titleLarge, 19, FontWeight.w700, height: 1.3),
    titleMedium: t(baseText.titleMedium, 16, FontWeight.w700, height: 1.35),
    titleSmall: t(baseText.titleSmall, 14, FontWeight.w600, height: 1.35),
    bodyLarge: t(baseText.bodyLarge, 16, FontWeight.w400, height: 1.5),
    bodyMedium: t(baseText.bodyMedium, 14, FontWeight.w400, height: 1.48),
    bodySmall: t(baseText.bodySmall, 12, FontWeight.w500, height: 1.4),
    labelLarge: t(baseText.labelLarge, 15, FontWeight.w700, height: 1.2),
    labelMedium: t(baseText.labelMedium, 13, FontWeight.w600, height: 1.25),
    labelSmall: t(
      baseText.labelSmall,
      11,
      FontWeight.w600,
      height: 1.25,
      spacing: 0.2,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [nc],
    fontFamily: family,
    textTheme: textTheme,
    scaffoldBackgroundColor: nc.canvas,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: nc.canvas,
      foregroundColor: nc.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    dividerTheme: DividerThemeData(color: nc.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: nc.ink, size: 22),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: nc.surface,
      hintStyle: textTheme.bodyMedium?.copyWith(color: nc.muted),
      labelStyle: textTheme.bodyMedium?.copyWith(color: nc.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: nc.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: nc.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: nc.blue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: nc.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: nc.danger, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: nc.blue,
        foregroundColor: nc.onBlue,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: textTheme.labelLarge,
        shape: const StadiumBorder(),
        elevation: 0,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: nc.blue,
      foregroundColor: nc.onBlue,
      elevation: 0,
      highlightElevation: 0,
      shape: const CircleBorder(),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: nc.ink,
        backgroundColor: nc.surface,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: textTheme.labelLarge,
        side: BorderSide(color: nc.border),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: nc.ink,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: textTheme.labelLarge,
        shape: const StadiumBorder(),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: nc.ink,
        minimumSize: const Size(44, 44),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return nc.onBlue;
        return isDark ? const Color(0xFF98A6C6) : Colors.white;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return nc.blue;
        return isDark ? const Color(0xFF34415F) : const Color(0xFFC5D2F4);
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return nc.blue;
        return isDark ? const Color(0xFF435273) : const Color(0xFFB7C6EE);
      }),
      trackOutlineWidth: const WidgetStatePropertyAll(0),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return nc.blue;
        return Colors.transparent;
      }),
      checkColor: WidgetStatePropertyAll(nc.onBlue),
      side: BorderSide(color: nc.muted, width: 1.6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: nc.blueInk),
    chipTheme: ChipThemeData(
      backgroundColor: nc.surface,
      selectedColor: nc.blue,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: textTheme.labelMedium?.copyWith(color: nc.ink),
      secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: nc.onBlue),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      showCheckmark: false,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: nc.ink,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: nc.onInk,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: nc.onInk,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: nc.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: nc.muted,
        height: 1.5,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: nc.surface,
      modalBackgroundColor: nc.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: nc.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      headerForegroundColor: nc.ink,
      dayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return nc.onBlue;
        return nc.ink;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return nc.blue;
        return Colors.transparent;
      }),
      todayBorder: BorderSide(color: nc.blue),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: nc.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      hourMinuteColor: nc.surfaceAlt,
      hourMinuteTextColor: nc.ink,
      dialBackgroundColor: nc.surfaceAlt,
      dialHandColor: nc.blue,
      dayPeriodColor: nc.blue,
      dayPeriodTextColor: nc.onBlue,
      entryModeIconColor: nc.muted,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: nc.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: nc.shadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: nc.border),
      ),
      textStyle: textTheme.bodyMedium,
    ),
  );
}

extension NoteContext on BuildContext {
  NoteColors get nc => Theme.of(this).extension<NoteColors>()!;
  AppLocalizations get l => AppLocalizations.of(this);
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color noteColor(String key) => noteColorFor(key, Theme.of(this).brightness);
}
