import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// ماشي! — هوية بصرية مستوحاة من BlaBlaCar
// ═══════════════════════════════════════════════════════════════════════════════

/// ألوان "ماشي!" الرسمية — مستخرجة من هوية BlaBlaCar 2024–2026
class MashiColors {
  MashiColors._();

  // ── Primary ───────────────────────────────────────────────────────────────
  static const Color primary     = Color(0xFF0C6AE4); // BlaBlaCar True Blue
  static const Color primaryDark = Color(0xFF0050B5); // pressed / hover
  static const Color primaryLight= Color(0xFF4D9AFF); // lighter variant

  // ── Backgrounds & Surfaces ────────────────────────────────────────────────
  static const Color background  = Color(0xFFFFFFFF); // white
  static const Color surface     = Color(0xFFF0F6FF); // light blue tint
  static const Color surfaceAlt  = Color(0xFFF7F8FA); // very light grey

  // ── Text ──────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1A1A2E); // dark navy
  static const Color textMuted   = Color(0xFF666677); // secondary text
  static const Color textHint    = Color(0xFF9CA3AF); // placeholder

  // ── Borders & Dividers ────────────────────────────────────────────────────
  static const Color border      = Color(0xFFE8EBF4); // card border
  static const Color divider     = Color(0xFFEEEFF4); // divider line

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color success     = Color(0xFF34A85A); // verified / success
  static const Color error       = Color(0xFFE53E3E); // error / danger
  static const Color warning     = Color(0xFFF59E0B); // warning

  // ── Misc ──────────────────────────────────────────────────────────────────
  static const Color white       = Color(0xFFFFFFFF);
  static const Color shimmer     = Color(0xFFE8EBF4);
}

/// الـ Theme الرسمي لتطبيق "ماشي!"
class AppTheme {
  AppTheme._();

  // ── Backward-compatible aliases ───────────────────────────────────────────
  // (عشان الكود الموجود ما ينكسر — كل الملفات اللي بتستخدم AppTheme.primaryColor إلخ)
  static const Color primaryColor    = MashiColors.primary;
  static const Color accentColor     = MashiColors.primaryLight;
  static const Color backgroundColor = MashiColors.surface;
  static const Color textDark        = MashiColors.textPrimary;
  static const Color textLight       = MashiColors.textMuted;
  static const Color white           = MashiColors.white;

  // ── خط Tajawal — حديث ونظيف للعربي ──────────────────────────────────────
  static String? get _fontFamily => GoogleFonts.tajawal().fontFamily;

  static TextTheme get _textTheme {
    return GoogleFonts.tajawalTextTheme().copyWith(
      displayLarge:  TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.bold),
      displayMedium: TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.bold),
      displaySmall:  TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.w600),
      headlineLarge: TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.bold),
      headlineMedium:TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.w600),
      titleLarge:    TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 20),
      titleMedium:   TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.w600),
      bodyLarge:     TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary),
      bodyMedium:    TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary),
      bodySmall:     TextStyle(fontFamily: _fontFamily, color: MashiColors.textMuted),
      labelLarge:    TextStyle(fontFamily: _fontFamily, color: MashiColors.textPrimary, fontWeight: FontWeight.w600),
    );
  }

  // ── Light Theme ───────────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      primaryColor: MashiColors.primary,
      scaffoldBackgroundColor: MashiColors.background,
      fontFamily: _fontFamily,

      colorScheme: const ColorScheme.light(
        primary: MashiColors.primary,
        onPrimary: MashiColors.white,
        secondary: MashiColors.primaryLight,
        onSecondary: MashiColors.white,
        surface: MashiColors.background,
        onSurface: MashiColors.textPrimary,
        error: MashiColors.error,
        onError: MashiColors.white,
        outline: MashiColors.border,
      ),

      textTheme: _textTheme,

      // ── AppBar ──────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: MashiColors.background,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        iconTheme: const IconThemeData(color: MashiColors.textPrimary),
        titleTextStyle: TextStyle(
          color: MashiColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: _fontFamily,
        ),
      ),

      // ── Elevated Button ─────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MashiColors.primary,
          foregroundColor: MashiColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: _fontFamily,
          ),
        ),
      ),

      // ── Outlined Button ─────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MashiColors.primary,
          side: const BorderSide(color: MashiColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: _fontFamily,
          ),
        ),
      ),

      // ── Text Button ─────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MashiColors.primary,
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: _fontFamily,
          ),
        ),
      ),

      // ── FAB ─────────────────────────────────────────────────────────────
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: MashiColors.primary,
        foregroundColor: MashiColors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),

      // ── Input Decoration ────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MashiColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MashiColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MashiColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MashiColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MashiColors.error),
        ),
        hintStyle: TextStyle(
          color: MashiColors.textHint,
          fontFamily: _fontFamily,
        ),
        labelStyle: TextStyle(
          color: MashiColors.textMuted,
          fontFamily: _fontFamily,
        ),
      ),

      // ── Card ────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: MashiColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: MashiColors.border),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),

      // ── Bottom Navigation ───────────────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: MashiColors.white,
        elevation: 8,
        indicatorColor: MashiColors.primary.withValues(alpha: 0.1),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFamily: _fontFamily,
          ),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(size: 24),
        ),
      ),

      // ── Bottom Sheet ────────────────────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: MashiColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      // ── Chip ────────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: MashiColors.surface,
        selectedColor: MashiColors.primary,
        labelStyle: TextStyle(fontFamily: _fontFamily, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        side: BorderSide.none,
      ),

      // ── Snackbar ────────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MashiColors.textPrimary,
        contentTextStyle: TextStyle(
          color: MashiColors.white,
          fontFamily: _fontFamily,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      // ── Divider ─────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: MashiColors.divider,
        thickness: 1,
        space: 1,
      ),

      // ── Switch ──────────────────────────────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(MashiColors.primary),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return MashiColors.primary.withValues(alpha: 0.4);
          }
          return MashiColors.border;
        }),
      ),

      // ── List Tile ───────────────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontWeight: FontWeight.w600,
          color: MashiColors.textPrimary,
          fontSize: 16,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          color: MashiColors.textMuted,
          fontSize: 13,
        ),
      ),
    );
  }
// ── Dark Mode Colors ────────────────────────────────────────────────────────
  static const Color darkBackground  = Color(0xFF121212); 
  static const Color darkSurface     = Color(0xFF1E1E2C); 
  static const Color darkSurfaceAlt  = Color(0xFF252536); 
  static const Color darkTextPrimary = Color(0xFFEAEAF0); 
  static const Color darkTextMuted   = Color(0xFF9999AA); 
  static const Color darkTextHint    = Color(0xFF666677); 
  static const Color darkBorder      = Color(0xFF2E2E42); 
  static const Color darkDivider     = Color(0xFF2A2A3E); 
  static const Color primaryDarkBlue = Color(0xFF4D9AFF); 

  // ── Dark Theme TextTheme ───────────────────────────────────────────────────
  static TextTheme get _darkTextTheme {
    return GoogleFonts.tajawalTextTheme().copyWith(
      displayLarge:  TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.bold),
      displayMedium: TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.bold),
      displaySmall:  TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.w600),
      headlineLarge: TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.bold),
      headlineMedium:TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.w600),
      titleLarge:    TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.bold, fontSize: 20),
      titleMedium:   TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.w600),
      bodyLarge:     TextStyle(fontFamily: _fontFamily, color: darkTextPrimary),
      bodyMedium:    TextStyle(fontFamily: _fontFamily, color: darkTextPrimary),
      bodySmall:     TextStyle(fontFamily: _fontFamily, color: darkTextMuted),
      labelLarge:    TextStyle(fontFamily: _fontFamily, color: darkTextPrimary, fontWeight: FontWeight.w600),
    );
  }

  // ── Dark Theme ────────────────────────────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryDarkBlue,
      scaffoldBackgroundColor: darkBackground,
      fontFamily: _fontFamily,

      colorScheme: const ColorScheme.dark(
        primary: primaryDarkBlue,
        onPrimary: MashiColors.white,
        secondary: MashiColors.primaryLight,
        onSecondary: MashiColors.white,
        surface: darkSurface,
        onSurface: darkTextPrimary,
        error: MashiColors.error,
        onError: MashiColors.white,
        outline: darkBorder,
      ),

      textTheme: _darkTextTheme,

      // ── AppBar ──────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: darkBackground,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        iconTheme: const IconThemeData(color: darkTextPrimary),
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: _fontFamily,
        ),
      ),

      // ── Elevated Button ─────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryDarkBlue,
          foregroundColor: MashiColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: _fontFamily,
          ),
        ),
      ),

      // ── Outlined Button ─────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryDarkBlue,
          side: const BorderSide(color: primaryDarkBlue, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: _fontFamily,
          ),
        ),
      ),

      // ── Text Button ─────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryDarkBlue,
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: _fontFamily,
          ),
        ),
      ),

      // ── FAB ─────────────────────────────────────────────────────────────
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryDarkBlue,
        foregroundColor: MashiColors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),

      // ── Input Decoration ────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryDarkBlue, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MashiColors.error),
        ),
        hintStyle: TextStyle(
          color: darkTextHint,
          fontFamily: _fontFamily,
        ),
        labelStyle: TextStyle(
          color: darkTextMuted,
          fontFamily: _fontFamily,
        ),
      ),

      // ── Card ────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),

      // ── Bottom Navigation ───────────────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurface,
        elevation: 8,
        indicatorColor: primaryDarkBlue.withValues(alpha: 0.1),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFamily: _fontFamily,
            color: darkTextPrimary,
          ),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(size: 24, color: darkTextPrimary),
        ),
      ),

      // ── Bottom Sheet ────────────────────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      // ── Chip ────────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceAlt,
        selectedColor: primaryDarkBlue,
        labelStyle: TextStyle(fontFamily: _fontFamily, fontSize: 13, color: darkTextPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        side: BorderSide.none,
      ),

      // ── Snackbar ────────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MashiColors.textPrimary, // keep it dark for both
        contentTextStyle: TextStyle(
          color: MashiColors.white,
          fontFamily: _fontFamily,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      // ── Divider ─────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: darkDivider,
        thickness: 1,
        space: 1,
      ),

      // ── Switch ──────────────────────────────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(primaryDarkBlue),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryDarkBlue.withValues(alpha: 0.4);
          }
          return darkBorder;
        }),
      ),

      // ── List Tile ───────────────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary,
          fontSize: 16,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          color: darkTextMuted,
          fontSize: 13,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── ماشي! Logo Widget ──────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

/// شعار "ماشي!" — مستوحى من BlaBlaCar quotation marks
class MashiLogo extends StatelessWidget {
  final double size;
  final Color? color;

  const MashiLogo({super.key, this.size = 48, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? MashiColors.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Quotation marks icon — مثل BlaBlaCar 66
        Icon(Icons.format_quote_rounded, color: c, size: size * 0.7),
        const SizedBox(width: 4),
        Text(
          'ماشي!',
          style: TextStyle(
            fontFamily: GoogleFonts.tajawal().fontFamily,
            fontSize: size * 0.65,
            fontWeight: FontWeight.w900,
            color: c,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
