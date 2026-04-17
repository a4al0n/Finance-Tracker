// lib/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Accent colors — одинаковые для обеих тем
  static const neonGreen  = Color(0xFF00C853);
  static const neonBlue   = Color(0xFF00B0FF);
  static const neonPink   = Color(0xFFFF1744);
  static const neonYellow = Color(0xFFFFD600);

  static const incomeColor  = Color(0xFF00C853);
  static const expenseColor = Color(0xFFFF1744);

  // ── DARK ──────────────────────────────────────────
  static const darkBg             = Color(0xFF0D0F1A);
  static const darkSurface        = Color(0xFF151829);
  static const darkSurfaceElev    = Color(0xFF1E2235);
  static const darkCard           = Color(0xFF232741);
  static const darkCardBorder     = Color(0xFF2E3352);
  static const darkTextPrimary    = Color(0xFFF0F2FF);
  static const darkTextSecondary  = Color(0xFF8B90B3);
  static const darkTextMuted      = Color(0xFF4A5080);

  // ── LIGHT ─────────────────────────────────────────
  static const lightBg            = Color(0xFFF4F6FF);
  static const lightSurface       = Color(0xFFFFFFFF);
  static const lightSurfaceElev   = Color(0xFFEEF0FB);
  static const lightCard          = Color(0xFFFFFFFF);
  static const lightCardBorder    = Color(0xFFDDE1F5);
  static const lightTextPrimary   = Color(0xFF0D0F1A);
  static const lightTextSecondary = Color(0xFF4A5080);
  static const lightTextMuted     = Color(0xFF9BA3CC);
}

// Token-based helper — читается из контекста
class AppTheme {
  // ── Dark palette (static for widgets that don't have context) ──
  static const Color bg             = AppColors.darkBg;
  static const Color surface        = AppColors.darkSurface;
  static const Color surfaceElevated= AppColors.darkSurfaceElev;
  static const Color card           = AppColors.darkCard;
  static const Color cardBorder     = AppColors.darkCardBorder;
  static const Color textPrimary    = AppColors.darkTextPrimary;
  static const Color textSecondary  = AppColors.darkTextSecondary;
  static const Color textMuted      = AppColors.darkTextMuted;

  static const Color neonGreen  = AppColors.neonGreen;
  static const Color neonBlue   = AppColors.neonBlue;
  static const Color neonPink   = AppColors.neonPink;
  static const Color neonYellow = AppColors.neonYellow;
  static const Color incomeColor  = AppColors.incomeColor;
  static const Color expenseColor = AppColors.expenseColor;

  // ── Build ThemeData ────────────────────────────────────────────
  static ThemeData buildDark()  => _build(Brightness.dark);
  static ThemeData buildLight() => _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final bgColor          = isDark ? AppColors.darkBg            : AppColors.lightBg;
    final surfaceColor     = isDark ? AppColors.darkSurface        : AppColors.lightSurface;
    final surfaceElevColor = isDark ? AppColors.darkSurfaceElev    : AppColors.lightSurfaceElev;
    final cardColor        = isDark ? AppColors.darkCard           : AppColors.lightCard;
    final borderColor      = isDark ? AppColors.darkCardBorder     : AppColors.lightCardBorder;
    final textPrim         = isDark ? AppColors.darkTextPrimary    : AppColors.lightTextPrimary;
    final textSec          = isDark ? AppColors.darkTextSecondary  : AppColors.lightTextSecondary;
    final textMut          = isDark ? AppColors.darkTextMuted      : AppColors.lightTextMuted;

    final textTheme = GoogleFonts.spaceGroteskTextTheme(TextTheme(
      displayLarge:  TextStyle(color: textPrim,  fontWeight: FontWeight.w700),
      displayMedium: TextStyle(color: textPrim,  fontWeight: FontWeight.w700),
      headlineLarge: TextStyle(color: textPrim,  fontWeight: FontWeight.w700),
      headlineMedium:TextStyle(color: textPrim,  fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(color: textPrim,  fontWeight: FontWeight.w600),
      titleLarge:    TextStyle(color: textPrim,  fontWeight: FontWeight.w600),
      titleMedium:   TextStyle(color: textPrim,  fontWeight: FontWeight.w500),
      titleSmall:    TextStyle(color: textSec,   fontWeight: FontWeight.w500),
      bodyLarge:     TextStyle(color: textPrim),
      bodyMedium:    TextStyle(color: textSec),
      bodySmall:     TextStyle(color: textMut),
      labelLarge:    TextStyle(color: textPrim,  fontWeight: FontWeight.w600),
    ));

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: bgColor,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary:          AppColors.neonGreen,
        onPrimary:        bgColor,
        secondary:        AppColors.neonBlue,
        onSecondary:      bgColor,
        error:            AppColors.neonPink,
        onError:          Colors.white,
        surface:          surfaceColor,
        onSurface:        textPrim,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: textPrim),
        titleTextStyle: GoogleFonts.spaceGrotesk(
            color: textPrim, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: AppColors.neonGreen,
        unselectedItemColor: textMut,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.neonGreen, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.neonPink),
        ),
        labelStyle: TextStyle(color: textSec),
        hintStyle: TextStyle(color: textMut),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.neonGreen,
          foregroundColor: bgColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: isDark ? 0 : 1,
        shadowColor: isDark ? Colors.transparent : borderColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 0.5),
        ),
      ),
      dividerColor: borderColor,
      popupMenuTheme: PopupMenuThemeData(
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor, width: 0.5),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: AppColors.neonGreen,
        labelColor: AppColors.neonGreen,
        unselectedLabelColor: textMut,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      extensions: [
        AppThemeExtension(
          bgColor:           bgColor,
          surfaceColor:      surfaceColor,
          surfaceElevColor:  surfaceElevColor,
          cardColor:         cardColor,
          borderColor:       borderColor,
          textPrimary:       textPrim,
          textSecondary:     textSec,
          textMuted:         textMut,
          isDark:            isDark,
        ),
      ],
    );
  }
}

// ── Theme Extension (read via context.appTheme) ────────────────────────────
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final Color bgColor;
  final Color surfaceColor;
  final Color surfaceElevColor;
  final Color cardColor;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final bool isDark;

  const AppThemeExtension({
    required this.bgColor,
    required this.surfaceColor,
    required this.surfaceElevColor,
    required this.cardColor,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.isDark,
  });

  @override
  AppThemeExtension copyWith({
    Color? bgColor, Color? surfaceColor, Color? surfaceElevColor,
    Color? cardColor, Color? borderColor, Color? textPrimary,
    Color? textSecondary, Color? textMuted, bool? isDark,
  }) => AppThemeExtension(
    bgColor:          bgColor          ?? this.bgColor,
    surfaceColor:     surfaceColor     ?? this.surfaceColor,
    surfaceElevColor: surfaceElevColor ?? this.surfaceElevColor,
    cardColor:        cardColor        ?? this.cardColor,
    borderColor:      borderColor      ?? this.borderColor,
    textPrimary:      textPrimary      ?? this.textPrimary,
    textSecondary:    textSecondary    ?? this.textSecondary,
    textMuted:        textMuted        ?? this.textMuted,
    isDark:           isDark           ?? this.isDark,
  );

  @override
  AppThemeExtension lerp(AppThemeExtension? other, double t) {
    if (other == null) return this;
    return AppThemeExtension(
      bgColor:          Color.lerp(bgColor, other.bgColor, t)!,
      surfaceColor:     Color.lerp(surfaceColor, other.surfaceColor, t)!,
      surfaceElevColor: Color.lerp(surfaceElevColor, other.surfaceElevColor, t)!,
      cardColor:        Color.lerp(cardColor, other.cardColor, t)!,
      borderColor:      Color.lerp(borderColor, other.borderColor, t)!,
      textPrimary:      Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary:    Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted:        Color.lerp(textMuted, other.textMuted, t)!,
      isDark:           t < 0.5 ? isDark : other.isDark,
    );
  }
}

// ── Convenience extension ────────────────────────────────────────────────────
extension ThemeContextX on BuildContext {
  AppThemeExtension get ct =>
      Theme.of(this).extension<AppThemeExtension>()!;
  bool get isDark => ct.isDark;
}