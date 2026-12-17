// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

@immutable
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color danger;
  final Color onDanger;
  final Color subtleText;
  final Color cardHighlight;
  final Color sheetPaper;
  final Color sheetInk;
  final Color sheetStaff;
  final Color annotationRed;
  final Color annotationBlue;
  final Color annotationGreen;
  final Color annotationAmber;

  const AppColorsExtension({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.danger,
    required this.onDanger,
    required this.subtleText,
    required this.cardHighlight,
    required this.sheetPaper,
    required this.sheetInk,
    required this.sheetStaff,
    required this.annotationRed,
    required this.annotationBlue,
    required this.annotationGreen,
    required this.annotationAmber,
  });

  @override
  AppColorsExtension copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? danger,
    Color? onDanger,
    Color? subtleText,
    Color? cardHighlight,
    Color? sheetPaper,
    Color? sheetInk,
    Color? sheetStaff,
    Color? annotationRed,
    Color? annotationBlue,
    Color? annotationGreen,
    Color? annotationAmber,
  }) {
    return AppColorsExtension(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      subtleText: subtleText ?? this.subtleText,
      cardHighlight: cardHighlight ?? this.cardHighlight,
      sheetPaper: sheetPaper ?? this.sheetPaper,
      sheetInk: sheetInk ?? this.sheetInk,
      sheetStaff: sheetStaff ?? this.sheetStaff,
      annotationRed: annotationRed ?? this.annotationRed,
      annotationBlue: annotationBlue ?? this.annotationBlue,
      annotationGreen: annotationGreen ?? this.annotationGreen,
      annotationAmber: annotationAmber ?? this.annotationAmber,
    );
  }

  @override
  AppColorsExtension lerp(ThemeExtension<AppColorsExtension>? other, double t) {
    if (other is! AppColorsExtension) return this;
    return AppColorsExtension(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      cardHighlight: Color.lerp(cardHighlight, other.cardHighlight, t)!,
      sheetPaper: Color.lerp(sheetPaper, other.sheetPaper, t)!,
      sheetInk: Color.lerp(sheetInk, other.sheetInk, t)!,
      sheetStaff: Color.lerp(sheetStaff, other.sheetStaff, t)!,
      annotationRed: Color.lerp(annotationRed, other.annotationRed, t)!,
      annotationBlue: Color.lerp(annotationBlue, other.annotationBlue, t)!,
      annotationGreen: Color.lerp(annotationGreen, other.annotationGreen, t)!,
      annotationAmber: Color.lerp(annotationAmber, other.annotationAmber, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;

  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusPill = 999.0;

  static const double iconXs = 14.0;
  static const double iconSm = 18.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;
  static const double iconXl = 48.0;

  static const double buttonHeight = 48.0;
  static const double chipHeight = 36.0;
  static const double inputHeight = 48.0;
  static const double thumbnailSize = 56.0;
  static const double thumbnailLarge = 72.0;
  static const double touchTargetMin = 48.0;
  static const double indexRailWidth = 26.0;
  static const double readerBarHeight = 56.0;
  static const double toolDialSize = 44.0;
  static const double beatDotSize = 14.0;
  static const double beatDotActiveSize = 20.0;
  static const double chordBadgeWidth = 54.0;
  static const double gridCardHeight = 148.0;
  static const double collectionCardHeight = 136.0;
  static const double audioBarCompactHeight = 64.0;
  static const double metronomePanelMaxWidth = 340.0;

  static const double opacityDisabled = 0.38;
  static const double opacityHint = 0.6;
  static const double opacityOverlay = 0.88;
  static const double opacitySubtle = 0.14;
  static const double opacityHalfTurn = 0.42;
  static const double opacityHighlighter = 0.35;

  static const double borderDefault = 1.0;
  static const double borderSelected = 1.8;
  static const double borderThick = 2.0;
  static const double elevationNone = 0.0;
  static const double elevationCard = 2.0;
  static const double elevationOverlay = 8.0;

  static const _stageDarkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE8A838),
    onPrimary: Color(0xFF1A1204),
    primaryContainer: Color(0xFF3D2C10),
    onPrimaryContainer: Color(0xFFFFDF9E),
    secondary: Color(0xFF7FA6C9),
    onSecondary: Color(0xFF0A1926),
    secondaryContainer: Color(0xFF1E2D3D),
    onSecondaryContainer: Color(0xFFCDE3F7),
    tertiary: Color(0xFF9EC5AB),
    onTertiary: Color(0xFF0B2114),
    tertiaryContainer: Color(0xFF1D3626),
    onTertiaryContainer: Color(0xFFD0F0DA),
    error: Color(0xFFF26D6D),
    onError: Color(0xFF2B0707),
    errorContainer: Color(0xFF4F1616),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0F1218),
    onSurface: Color(0xFFF1EFE9),
    surfaceContainerLowest: Color(0xFF090B0F),
    surfaceContainerLow: Color(0xFF151922),
    surfaceContainer: Color(0xFF1B202B),
    surfaceContainerHigh: Color(0xFF232937),
    surfaceContainerHighest: Color(0xFF2C3344),
    onSurfaceVariant: Color(0xFF9BA3B4),
    outline: Color(0xFF333B4D),
    outlineVariant: Color(0xFF232836),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF5F2EA),
    onInverseSurface: Color(0xFF171A21),
    inversePrimary: Color(0xFF9C6914),
  );

  static const _studioLightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFB57614),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFAE4B8),
    onPrimaryContainer: Color(0xFF2E1B02),
    secondary: Color(0xFF3B6387),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFD6E6F5),
    onSecondaryContainer: Color(0xFF0F2438),
    tertiary: Color(0xFF3A6B4C),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFD3ECDC),
    onTertiaryContainer: Color(0xFF0D2617),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFF6F4EE),
    onSurface: Color(0xFF181A20),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEEEBE2),
    surfaceContainer: Color(0xFFE8E4D9),
    surfaceContainerHigh: Color(0xFFDFDAD0),
    surfaceContainerHighest: Color(0xFFD6D0C4),
    onSurfaceVariant: Color(0xFF5A6070),
    outline: Color(0xFFC5BFB3),
    outlineVariant: Color(0xFFDFDAD0),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF171A21),
    onInverseSurface: Color(0xFFF1EFE9),
    inversePrimary: Color(0xFFE8A838),
  );

  static ThemeData buildDarkTheme() => _buildTheme(
        colorScheme: _stageDarkScheme,
        appColors: const AppColorsExtension(
          success: Color(0xFF34D399),
          onSuccess: Color(0xFF052E1E),
          warning: Color(0xFFFBBF24),
          onWarning: Color(0xFF2E1E02),
          danger: Color(0xFFF87171),
          onDanger: Color(0xFF330808),
          subtleText: Color(0xFF9BA3B4),
          cardHighlight: Color(0xFF212735),
          sheetPaper: Color(0xFFFAF7F0),
          sheetInk: Color(0xFF171A21),
          sheetStaff: Color(0xFF474C59),
          annotationRed: Color(0xFFE11D48),
          annotationBlue: Color(0xFF2563EB),
          annotationGreen: Color(0xFF059669),
          annotationAmber: Color(0xFFD97706),
        ),
      );

  static ThemeData buildLightTheme() => _buildTheme(
        colorScheme: _studioLightScheme,
        appColors: const AppColorsExtension(
          success: Color(0xFF059669),
          onSuccess: Color(0xFFFFFFFF),
          warning: Color(0xFFD97706),
          onWarning: Color(0xFFFFFFFF),
          danger: Color(0xFFDC2626),
          onDanger: Color(0xFFFFFFFF),
          subtleText: Color(0xFF5A6070),
          cardHighlight: Color(0xFFEDE8DC),
          sheetPaper: Color(0xFFFFFDF9),
          sheetInk: Color(0xFF16181E),
          sheetStaff: Color(0xFF4A4E5A),
          annotationRed: Color(0xFFE11D48),
          annotationBlue: Color(0xFF2563EB),
          annotationGreen: Color(0xFF059669),
          annotationAmber: Color(0xFFD97706),
        ),
      );

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required AppColorsExtension appColors,
  }) {
    final textTheme = _buildTextTheme(colorScheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarThemeData(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: colorScheme.brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: elevationNone,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          side: BorderSide(color: colorScheme.outline),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: borderThick,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacingMd,
          vertical: 12,
        ),
        labelStyle: textTheme.bodyMedium,
        hintStyle: textTheme.bodyMedium?.copyWith(color: appColors.subtleText),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        selectedColor: colorScheme.primaryContainer,
        labelStyle: textTheme.labelMedium,
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusPill),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: borderDefault,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelSmall),
      ),
      extensions: [appColors],
    );
  }

  static TextTheme _buildTextTheme(ColorScheme colorScheme) {
    final base = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData(colorScheme: colorScheme, useMaterial3: true).textTheme,
    );
    return base.copyWith(
      headlineLarge: GoogleFonts.fraunces(
        textStyle: base.headlineLarge,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      headlineMedium: GoogleFonts.fraunces(
        textStyle: base.headlineMedium,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      labelMedium: base.labelMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      bodySmall: GoogleFonts.jetBrainsMono(
        textStyle: base.bodySmall,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  static TextStyle scorePaperTitle(BuildContext context) {
    final appColors = Theme.of(context).extension<AppColorsExtension>()!;
    return GoogleFonts.fraunces(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: appColors.sheetInk,
      letterSpacing: -0.2,
    );
  }

  static TextStyle scorePaperMeta(BuildContext context) {
    final appColors = Theme.of(context).extension<AppColorsExtension>()!;
    return GoogleFonts.fraunces(
      fontSize: 13,
      fontStyle: FontStyle.italic,
      color: appColors.sheetStaff,
    );
  }

  static TextStyle chordLineStyle(BuildContext context, double scale) {
    final theme = Theme.of(context);
    return GoogleFonts.jetBrainsMono(
      fontSize: 13 * scale,
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.primary,
      height: 1.2,
    );
  }

  static TextStyle lyricLineStyle(BuildContext context, double scale) {
    final appColors = Theme.of(context).extension<AppColorsExtension>()!;
    return GoogleFonts.jetBrainsMono(
      fontSize: 14 * scale,
      fontWeight: FontWeight.w500,
      color: appColors.sheetInk,
      height: 1.45,
    );
  }
}
