import 'package:flutter/material.dart';

import '../../data/models/enums.dart';

/// Spacing & radius scale on a 4/8 grid.
abstract final class AppSpace {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
}

abstract final class AppRadius {
  static const double panel = 32;
  static const double card = 24;
  static const double input = 24;
  static const double pill = 999;
}

/// Central semantic color & surface tokens via Material 3 ThemeExtension.
/// No screen or shared widget should hard-code hex colors directly.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.accent,
    required this.onAccent,
    required this.dark,
    required this.onDark,
    required this.background,
    required this.surface,
    required this.secondarySurface,
    required this.panelSurface,
    required this.onPanel,
    required this.onPanelMuted,
    required this.panelBorder,
    required this.panelInnerSurface,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.success,
    required this.successSurface,
    required this.onSuccessSurface,
    required this.error,
    required this.errorSurface,
    required this.onErrorSurface,
    required this.warningSurface,
    required this.onWarningSurface,
    required this.skeleton,
    required this.scannerBackdrop,
    required this.scannerOverlay,
    required this.scannerForeground,
    required this.posterPaper,
    required this.posterInk,
    required this.posterMuted,
    required this.posterBorder,
  });

  final Color accent;
  final Color onAccent;
  final Color dark;
  final Color onDark;
  final Color background;
  final Color surface;
  final Color secondarySurface;
  final Color panelSurface;
  final Color onPanel;
  final Color onPanelMuted;
  final Color panelBorder;
  final Color panelInnerSurface;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color success;
  final Color successSurface;
  final Color onSuccessSurface;
  final Color error;
  final Color errorSurface;
  final Color onErrorSurface;
  final Color warningSurface;
  final Color onWarningSurface;
  final Color skeleton;
  final Color scannerBackdrop;
  final Color scannerOverlay;
  final Color scannerForeground;
  final Color posterPaper;
  final Color posterInk;
  final Color posterMuted;
  final Color posterBorder;

  static const AppThemeTokens light = AppThemeTokens(
    accent: Color(0xFFF8D061),
    onAccent: Color(0xFF222222),
    dark: Color(0xFF222222),
    onDark: Color(0xFFFBF9F7),
    background: Color(0xFFFBF9F7),
    surface: Color(0xFFFFFFFF),
    secondarySurface: Color(0xFFF3EEEA),
    panelSurface: Color(0xFF222222),
    onPanel: Color(0xFFFBF9F7),
    onPanelMuted: Color(0xFFBDB7B1),
    panelBorder: Color(0xFF3E3B38),
    panelInnerSurface: Color(0xFF2C2A28),
    border: Color(0xFFD9D2CC),
    textPrimary: Color(0xFF222222),
    textMuted: Color(0xFF6B645F),
    success: Color(0xFF15803D),
    successSurface: Color(0xFFE7F5EC),
    onSuccessSurface: Color(0xFF14532D),
    error: Color(0xFFB91C1C),
    errorSurface: Color(0xFFFDECEC),
    onErrorSurface: Color(0xFF991B1B),
    warningSurface: Color(0xFFF8D061),
    onWarningSurface: Color(0xFF222222),
    skeleton: Color(0xFFEAE3DC),
    scannerBackdrop: Color(0xFF141312),
    scannerOverlay: Color(0xB3222222),
    scannerForeground: Color(0xFFFBF9F7),
    posterPaper: Color(0xFFFFFFFF),
    posterInk: Color(0xFF222222),
    posterMuted: Color(0xFF6B645F),
    posterBorder: Color(0xFFD9D2CC),
  );

  static const AppThemeTokens darkTokens = AppThemeTokens(
    accent: Color(0xFFF8D061),
    onAccent: Color(0xFF222222),
    dark: Color(0xFF222222),
    onDark: Color(0xFFFBF9F7),
    background: Color(0xFF141312),
    surface: Color(0xFF1F1E1C),
    secondarySurface: Color(0xFF2A2826),
    panelSurface: Color(0xFF222222),
    onPanel: Color(0xFFFBF9F7),
    onPanelMuted: Color(0xFFBDB7B1),
    panelBorder: Color(0xFF423F3C),
    panelInnerSurface: Color(0xFF2C2A28),
    border: Color(0xFF3E3A36),
    textPrimary: Color(0xFFFBF9F7),
    textMuted: Color(0xFFBDB7B1),
    success: Color(0xFF4ADE80),
    successSurface: Color(0xFF132F1E),
    onSuccessSurface: Color(0xFFBBF7D0),
    error: Color(0xFFF87171),
    errorSurface: Color(0xFF3B1515),
    onErrorSurface: Color(0xFFFECACA),
    warningSurface: Color(0xFFF8D061),
    onWarningSurface: Color(0xFF222222),
    skeleton: Color(0xFF2F2D2A),
    scannerBackdrop: Color(0xFF141312),
    scannerOverlay: Color(0xB3222222),
    scannerForeground: Color(0xFFFBF9F7),
    posterPaper: Color(0xFFFFFFFF),
    posterInk: Color(0xFF222222),
    posterMuted: Color(0xFF6B645F),
    posterBorder: Color(0xFFD9D2CC),
  );

  @override
  AppThemeTokens copyWith({
    Color? accent,
    Color? onAccent,
    Color? dark,
    Color? onDark,
    Color? background,
    Color? surface,
    Color? secondarySurface,
    Color? panelSurface,
    Color? onPanel,
    Color? onPanelMuted,
    Color? panelBorder,
    Color? panelInnerSurface,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? success,
    Color? successSurface,
    Color? onSuccessSurface,
    Color? error,
    Color? errorSurface,
    Color? onErrorSurface,
    Color? warningSurface,
    Color? onWarningSurface,
    Color? skeleton,
    Color? scannerBackdrop,
    Color? scannerOverlay,
    Color? scannerForeground,
    Color? posterPaper,
    Color? posterInk,
    Color? posterMuted,
    Color? posterBorder,
  }) {
    return AppThemeTokens(
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      dark: dark ?? this.dark,
      onDark: onDark ?? this.onDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      panelSurface: panelSurface ?? this.panelSurface,
      onPanel: onPanel ?? this.onPanel,
      onPanelMuted: onPanelMuted ?? this.onPanelMuted,
      panelBorder: panelBorder ?? this.panelBorder,
      panelInnerSurface: panelInnerSurface ?? this.panelInnerSurface,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      onSuccessSurface: onSuccessSurface ?? this.onSuccessSurface,
      error: error ?? this.error,
      errorSurface: errorSurface ?? this.errorSurface,
      onErrorSurface: onErrorSurface ?? this.onErrorSurface,
      warningSurface: warningSurface ?? this.warningSurface,
      onWarningSurface: onWarningSurface ?? this.onWarningSurface,
      skeleton: skeleton ?? this.skeleton,
      scannerBackdrop: scannerBackdrop ?? this.scannerBackdrop,
      scannerOverlay: scannerOverlay ?? this.scannerOverlay,
      scannerForeground: scannerForeground ?? this.scannerForeground,
      posterPaper: posterPaper ?? this.posterPaper,
      posterInk: posterInk ?? this.posterInk,
      posterMuted: posterMuted ?? this.posterMuted,
      posterBorder: posterBorder ?? this.posterBorder,
    );
  }

  @override
  AppThemeTokens lerp(covariant ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      dark: Color.lerp(dark, other.dark, t)!,
      onDark: Color.lerp(onDark, other.onDark, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      secondarySurface:
          Color.lerp(secondarySurface, other.secondarySurface, t)!,
      panelSurface: Color.lerp(panelSurface, other.panelSurface, t)!,
      onPanel: Color.lerp(onPanel, other.onPanel, t)!,
      onPanelMuted: Color.lerp(onPanelMuted, other.onPanelMuted, t)!,
      panelBorder: Color.lerp(panelBorder, other.panelBorder, t)!,
      panelInnerSurface:
          Color.lerp(panelInnerSurface, other.panelInnerSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      onSuccessSurface:
          Color.lerp(onSuccessSurface, other.onSuccessSurface, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSurface: Color.lerp(errorSurface, other.errorSurface, t)!,
      onErrorSurface: Color.lerp(onErrorSurface, other.onErrorSurface, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      onWarningSurface:
          Color.lerp(onWarningSurface, other.onWarningSurface, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      scannerBackdrop: Color.lerp(scannerBackdrop, other.scannerBackdrop, t)!,
      scannerOverlay: Color.lerp(scannerOverlay, other.scannerOverlay, t)!,
      scannerForeground:
          Color.lerp(scannerForeground, other.scannerForeground, t)!,
      posterPaper: Color.lerp(posterPaper, other.posterPaper, t)!,
      posterInk: Color.lerp(posterInk, other.posterInk, t)!,
      posterMuted: Color.lerp(posterMuted, other.posterMuted, t)!,
      posterBorder: Color.lerp(posterBorder, other.posterBorder, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppThemeTokens get tokens =>
      Theme.of(this).extension<AppThemeTokens>() ?? AppThemeTokens.light;

  TextTheme get textStyles => Theme.of(this).textTheme;
}

abstract final class AppTypography {
  static const String fontFamily = 'Manrope';

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle dailyCode(Color color) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 42,
        fontWeight: FontWeight.w700,
        height: 1.05,
        letterSpacing: 6,
        fontFeatures: tabular,
        color: color,
      );

  static TextTheme buildTextTheme(AppThemeTokens t) {
    return TextTheme(
      // 24 title
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.4,
        color: t.textPrimary,
      ),
      // 18 section
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.2,
        color: t.textPrimary,
      ),
      // 15 body
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: t.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: t.textPrimary,
      ),
      // 13 caption
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: t.textMuted,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: t.textPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: t.textMuted,
      ),
    );
  }
}

IconData shopTypeIcon(ShopType type) {
  switch (type) {
    case ShopType.barbershop:
      return Icons.content_cut_rounded;
    case ShopType.clinic:
      return Icons.medical_services_outlined;
    case ShopType.government:
      return Icons.account_balance_outlined;
    case ShopType.restaurant:
      return Icons.restaurant_rounded;
    case ShopType.other:
      return Icons.storefront_rounded;
  }
}

ThemeData buildLightTheme() => _buildTheme(Brightness.light, AppThemeTokens.light);

ThemeData buildDarkTheme() =>
    _buildTheme(Brightness.dark, AppThemeTokens.darkTokens);

/// Backward-compatible alias used in tests/app.
ThemeData buildAppTheme() => buildLightTheme();

ThemeData _buildTheme(Brightness brightness, AppThemeTokens t) {
  final isDark = brightness == Brightness.dark;
  final primaryButtonBg = isDark ? t.accent : t.dark;
  final primaryButtonFg = isDark ? t.onAccent : t.onDark;

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: primaryButtonBg,
    onPrimary: primaryButtonFg,
    secondary: t.accent,
    onSecondary: t.onAccent,
    error: t.error,
    onError: t.onDark,
    surface: t.surface,
    onSurface: t.textPrimary,
    outline: t.border,
    surfaceContainerHighest: t.secondarySurface,
  );

  final textTheme = AppTypography.buildTextTheme(t);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppTypography.fontFamily,
    colorScheme: colorScheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: t.background,
    dividerColor: t.border,
    extensions: [t],
    appBarTheme: AppBarTheme(
      backgroundColor: t.background,
      foregroundColor: t.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: textTheme.titleMedium,
      iconTheme: IconThemeData(color: t.textPrimary),
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: t.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: AppSpace.x4,
      ),
      labelStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: t.textMuted,
      ),
      hintStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 15,
        color: t.textMuted,
      ),
      helperStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 13,
        color: t.textMuted,
      ),
      errorStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: t.error,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: t.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: t.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: t.textPrimary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: t.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: t.error, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        backgroundColor: primaryButtonBg,
        foregroundColor: primaryButtonFg,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: t.textPrimary,
        backgroundColor: t.surface,
        side: BorderSide(color: t.border),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: t.textPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: t.border),
      ),
      titleTextStyle: textTheme.titleMedium,
      contentTextStyle: textTheme.bodyMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.panel),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.dark,
      contentTextStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: t.onDark,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
  );
}
