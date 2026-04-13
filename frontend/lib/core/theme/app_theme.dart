import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// SwiftShare Design System — Neumorphic / Claymorphic Edition
///
/// A dark-first design system using Neumorphism (raised/pressed shadow pairs),
/// Claymorphism (soft inner glow on buttons), and Skeuomorphism (tactile depth).
///
/// Tokens derived from the SwiftShare reference design.
class AppTheme {
  AppTheme._();

  // ─────────────────────────────────────────────
  //  Brand / Accent Colors
  // ─────────────────────────────────────────────

  /// Primary accent — warm orange-red
  static const Color primaryColor = Color(0xFFFF6B4A);
  static const Color primaryLight = Color(0xFFFF8A6F);
  static const Color primaryDark = Color(0xFFE85A3A);

  /// Secondary accents
  static const Color accentColor = Color(0xFF4ECDC4);
  static const Color accentLight = Color(0xFF6FE4DC);
  static const Color amberColor = Color(0xFFFFB74D);
  static const Color roseColor = Color(0xFFFF5C8A);
  static const Color blueColor = Color(0xFF5BA4FF);

  // ─────────────────────────────────────────────
  //  Dark Theme Palette (Neumorphic Surface Stack)
  // ─────────────────────────────────────────────

  static const Color backgroundColor = Color(0xFF1E1E2A);
  static const Color surfaceColor = Color(0xFF252535);
  static const Color surfaceVariant = Color(0xFF2C2C3E);
  static const Color cardColor = Color(0xFF2A2A3C);
  static const Color cardHover = Color(0xFF303048);
  static const Color deepColor = Color(0xFF161622);
  static const Color elevatedColor = Color(0xFF323248);

  /// Warm-white text hierarchy — #F0EDE6 base
  static const Color textPrimary = Color(0xFFF0EDE6);
  static const Color textSecondary = Color(0x94F0EDE6);
  static const Color textTertiary = Color(0x47F0EDE6);
  static const Color textDisabled = Color(0x29F0EDE6);

  static const Color borderColor = Color(0x08FFFFFF);
  static const Color borderLight = Color(0x0AFFFFFF);
  static const Color dividerColor = Color(0xFF2C2C3E);

  // ─────────────────────────────────────────────
  //  Light Theme Palette
  // ─────────────────────────────────────────────

  static const Color lightBackgroundColor = Color(0xFFF5F5FA);
  static const Color lightSurfaceColor = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF0F0F5);
  static const Color lightCardColor = Color(0xFFFFFFFF);
  static const Color lightCardHover = Color(0xFFF8F8FC);
  static const Color lightElevatedColor = Color(0xFFFFFFFF);

  static const Color lightTextPrimary = Color(0xFF1E1E2A);
  static const Color lightTextSecondary = Color(0xFF5A5A6E);
  static const Color lightTextTertiary = Color(0xFF8E8E9E);
  static const Color lightTextDisabled = Color(0xFFB8B8C8);

  static const Color lightBorderColor = Color(0xFFE8E8F0);
  static const Color lightBorderLight = Color(0xFFF0F0F5);
  static const Color lightDividerColor = Color(0xFFF0F0F5);

  // ─────────────────────────────────────────────
  //  Semantic Colors
  // ─────────────────────────────────────────────

  static const Color successColor = Color(0xFF4ECDC4);
  static const Color successLight = Color(0xFF6FE4DC);
  static const Color warningColor = Color(0xFFFFB74D);
  static const Color warningLight = Color(0xFFFFCE7A);
  static const Color errorColor = Color(0xFFFF5252);
  static const Color errorLight = Color(0xFFFF8A8A);
  static const Color infoColor = Color(0xFF5BA4FF);
  static const Color infoLight = Color(0xFF8DC2FF);

  // ─────────────────────────────────────────────
  //  Neumorphic System
  // ─────────────────────────────────────────────

  static const NeuSystem neu = NeuSystem();

  // ─────────────────────────────────────────────
  //  Spacing System (4px base grid)
  // ─────────────────────────────────────────────

  static const _Spacing spacing = _Spacing();

  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;
  static const double spacingXXL = 48.0;

  // ─────────────────────────────────────────────
  //  Border Radius System
  // ─────────────────────────────────────────────

  static const _Radius radius = _Radius();

  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusXXL = 24.0;

  // ─────────────────────────────────────────────
  //  Shadow System
  // ─────────────────────────────────────────────

  static const _Shadows shadows = _Shadows();

  // ─────────────────────────────────────────────
  //  Gradient System
  // ─────────────────────────────────────────────

  static const _Gradients gradients = _Gradients();

  // ─────────────────────────────────────────────
  //  Animation Durations
  // ─────────────────────────────────────────────

  static const Duration animFast = Duration(milliseconds: 150);
  static const Duration animNormal = Duration(milliseconds: 250);
  static const Duration animSlow = Duration(milliseconds: 400);
  static const Duration animVerySlow = Duration(milliseconds: 600);

  static const String fontFamily = 'Inter';

  // ─────────────────────────────────────────────
  //  Dark Theme
  // ─────────────────────────────────────────────

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        primaryContainer: primaryDark,
        secondary: accentColor,
        secondaryContainer: Color(0xFF1A3D3A),
        tertiary: accentLight,
        surface: surfaceColor,
        surfaceContainerHighest: elevatedColor,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        onSurfaceVariant: textSecondary,
        error: errorColor,
        onError: Colors.white,
        outline: borderColor,
        outlineVariant: borderLight,
      ),
      textTheme: _buildTextTheme(isDark: true),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: spacingL, vertical: 14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.4),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: borderLight, width: 1),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: spacingL, vertical: 14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.3),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
          padding: const EdgeInsets.symmetric(horizontal: spacingM, vertical: spacingS),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: textSecondary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: backgroundColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: borderColor, width: 1)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: borderColor, width: 1)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: primaryColor, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: errorColor, width: 1)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: errorColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(color: textTertiary, fontSize: 14, fontWeight: FontWeight.w400),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 14, fontWeight: FontWeight.w500),
        floatingLabelStyle: const TextStyle(color: primaryColor, fontSize: 13, fontWeight: FontWeight.w500),
        prefixIconColor: textTertiary,
        suffixIconColor: textTertiary,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXL), side: const BorderSide(color: borderColor, width: 1)),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -0.3),
        iconTheme: IconThemeData(color: textPrimary, size: 22),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: primaryColor,
        unselectedItemColor: textTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.3),
        unselectedLabelStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w400),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: primaryColor.withValues(alpha: 0.15),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return const IconThemeData(color: primaryColor, size: 24);
          return const IconThemeData(color: textTertiary, size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primaryColor, letterSpacing: 0.2);
          return const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: textTertiary);
        }),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.only(topRight: Radius.circular(20), bottomRight: Radius.circular(20))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXL), side: const BorderSide(color: borderColor, width: 1)),
        titleTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
        dragHandleColor: textTertiary,
        dragHandleSize: Size(40, 4),
        showDragHandle: true,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: primaryColor.withValues(alpha: 0.2),
        disabledColor: surfaceVariant,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textSecondary),
        side: const BorderSide(color: borderColor, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primaryColor, unselectedLabelColor: textTertiary, indicatorColor: primaryColor,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w500), dividerHeight: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevatedColor,
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusM)),
        behavior: SnackBarBehavior.floating, elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: dividerColor, thickness: 1, space: 1),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: elevatedColor, borderRadius: BorderRadius.circular(radiusS), border: Border.all(color: borderColor, width: 0.5)),
        textStyle: const TextStyle(color: textPrimary, fontSize: 12, fontWeight: FontWeight.w500),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primaryColor, linearTrackColor: deepColor, circularTrackColor: deepColor),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : textTertiary),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primaryColor : borderColor),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primaryColor, inactiveTrackColor: deepColor, thumbColor: primaryColor,
        overlayColor: primaryColor.withValues(alpha: 0.12), trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Light Theme
  // ─────────────────────────────────────────────

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: lightBackgroundColor,
      colorScheme: const ColorScheme.light(
        primary: primaryColor, primaryContainer: primaryLight,
        secondary: accentColor, secondaryContainer: Color(0xFFB2FFFB),
        tertiary: accentLight, surface: lightSurfaceColor,
        surfaceContainerHighest: lightElevatedColor,
        onPrimary: Colors.white, onSecondary: Colors.white,
        onSurface: lightTextPrimary, onSurfaceVariant: lightTextSecondary,
        error: errorColor, onError: Colors.white,
        outline: lightBorderColor, outlineVariant: lightBorderLight,
      ),
      textTheme: _buildTextTheme(isDark: false),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor, foregroundColor: Colors.white, elevation: 0,
          shadowColor: Colors.transparent, minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: spacingL, vertical: 14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.4),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightTextPrimary, side: const BorderSide(color: lightBorderColor, width: 1.5),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: spacingL, vertical: 14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.3),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
          padding: const EdgeInsets.symmetric(horizontal: spacingM, vertical: spacingS),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: lightSurfaceVariant,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lightBorderColor, width: 1)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lightBorderColor, width: 1)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: primaryColor, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: errorColor, width: 1)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: errorColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(color: lightTextTertiary, fontSize: 14, fontWeight: FontWeight.w400),
        labelStyle: const TextStyle(color: lightTextSecondary, fontSize: 14, fontWeight: FontWeight.w500),
        floatingLabelStyle: const TextStyle(color: primaryColor, fontSize: 13, fontWeight: FontWeight.w500),
        prefixIconColor: lightTextTertiary, suffixIconColor: lightTextTertiary,
      ),
      cardTheme: CardThemeData(
        color: lightCardColor, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXL), side: const BorderSide(color: lightBorderColor, width: 0.5)),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent, foregroundColor: lightTextPrimary,
        elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w800, color: lightTextPrimary, letterSpacing: -0.3),
        iconTheme: IconThemeData(color: lightTextPrimary, size: 22),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightSurfaceColor, indicatorColor: primaryColor.withValues(alpha: 0.12),
        surfaceTintColor: Colors.transparent, elevation: 0, height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return const IconThemeData(color: primaryColor, size: 24);
          return const IconThemeData(color: lightTextTertiary, size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primaryColor, letterSpacing: 0.2);
          return const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: lightTextTertiary);
        }),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: lightSurfaceColor, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.only(topRight: Radius.circular(20), bottomRight: Radius.circular(20)))),
      dialogTheme: DialogThemeData(backgroundColor: lightCardColor, elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXL)),
        titleTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: lightTextPrimary)),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: lightSurfaceColor, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
        dragHandleColor: lightTextTertiary, dragHandleSize: Size(40, 4), showDragHandle: true),
      chipTheme: ChipThemeData(backgroundColor: lightSurfaceVariant, selectedColor: primaryColor.withValues(alpha: 0.12),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: lightTextSecondary),
        side: const BorderSide(color: lightBorderColor, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
      tabBarTheme: const TabBarThemeData(labelColor: primaryColor, unselectedLabelColor: lightTextTertiary,
        indicatorColor: primaryColor, indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w500), dividerHeight: 0),
      snackBarTheme: SnackBarThemeData(backgroundColor: lightTextPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusM)),
        behavior: SnackBarBehavior.floating, elevation: 0),
      dividerTheme: const DividerThemeData(color: lightDividerColor, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primaryColor, linearTrackColor: lightBorderColor, circularTrackColor: lightBorderColor),
    );
  }

  // ─────────────────────────────────────────────
  //  Shared Text Theme Builder
  // ─────────────────────────────────────────────

  static TextTheme _buildTextTheme({required bool isDark}) {
    final primary = isDark ? textPrimary : lightTextPrimary;
    final secondary = isDark ? textSecondary : lightTextSecondary;
    final tertiary = isDark ? textTertiary : lightTextTertiary;

    return TextTheme(
      displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: primary, height: 1.15, letterSpacing: -1.0),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: primary, height: 1.2, letterSpacing: -0.5),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: primary, height: 1.25, letterSpacing: -0.3),
      headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: primary, height: 1.3, letterSpacing: -0.2),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: primary, height: 1.3, letterSpacing: -0.2),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: primary, height: 1.35),
      titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primary, height: 1.4, letterSpacing: 0.1),
      titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary, height: 1.4, letterSpacing: 0.1),
      titleSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondary, height: 1.4, letterSpacing: 0.2),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: primary, height: 1.55),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: primary, height: 1.5),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: secondary, height: 1.5),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary, height: 1.4, letterSpacing: 0.3),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondary, height: 1.4, letterSpacing: 0.3),
      labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: tertiary, height: 1.4, letterSpacing: 0.5),
    );
  }

  // ─────────────────────────────────────────────
  //  Legacy / Backward-Compatible Aliases
  // ─────────────────────────────────────────────

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryColor, primaryLight], begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [surfaceColor, cardColor], begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  static const Duration animationDuration = Duration(milliseconds: 250);
  static const Duration fastAnimationDuration = Duration(milliseconds: 150);
  static const Duration slowAnimationDuration = Duration(milliseconds: 400);

  static List<BoxShadow> get cardShadow => shadows.neuUp;
  static List<BoxShadow> get buttonShadow => shadows.neuBtn;
  static const Color primaryColorEnd = primaryLight;
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
//  NEUMORPHIC SYSTEM
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

class NeuSystem {
  const NeuSystem();

  /// Standard raised neumorphic card decoration.
  BoxDecoration cardDecoration({Color? color, double borderRadius = 20}) {
    return BoxDecoration(
      color: color ?? AppTheme.cardColor,
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: const [
        BoxShadow(color: Color(0x80000000), offset: Offset(8, 8), blurRadius: 16),
        BoxShadow(color: Color(0x0BFFFFFF), offset: Offset(-8, -8), blurRadius: 16),
      ],
      border: Border.all(color: const Color(0x08FFFFFF), width: 1),
    );
  }

  /// Small raised neumorphic decoration.
  BoxDecoration smallCard({Color? color, double borderRadius = 14}) {
    return BoxDecoration(
      color: color ?? AppTheme.cardColor,
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: const [
        BoxShadow(color: Color(0x80000000), offset: Offset(4, 4), blurRadius: 10),
        BoxShadow(color: Color(0x0BFFFFFF), offset: Offset(-4, -4), blurRadius: 10),
      ],
      border: Border.all(color: const Color(0x08FFFFFF), width: 1),
    );
  }

  /// Pressed / inset neumorphic decoration.
  /// Simulated via darker color + top-left inner border highlight.
  BoxDecoration pressed({Color? color, double borderRadius = 14}) {
    final bg = color ?? AppTheme.deepColor;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: const Color(0x08FFFFFF), width: 1),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [const Color(0x18000000), Colors.transparent, const Color(0x08FFFFFF)],
        stops: const [0.0, 0.5, 1.0],
      ),
    );
  }

  /// Clay button decoration with outer shadow + clay overlay for inner glow.
  BoxDecoration clayButton({Color color = AppTheme.primaryColor, double borderRadius = 18}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: const [
        BoxShadow(color: Color(0x80000000), offset: Offset(6, 6), blurRadius: 14),
        BoxShadow(color: Color(0x0BFFFFFF), offset: Offset(-4, -4), blurRadius: 10),
      ],
    );
  }

  /// Deep inset container (thumbnail / well).
  /// Simulated via very dark bg + subtle inner border gradient.
  BoxDecoration deep({double borderRadius = 16}) {
    return BoxDecoration(
      color: AppTheme.deepColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: const Color(0x06FFFFFF), width: 1),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [const Color(0x20000000), AppTheme.deepColor, const Color(0x06FFFFFF)],
        stops: const [0.0, 0.5, 1.0],
      ),
    );
  }

  /// Clay button overlay gradient.
  LinearGradient get clayOverlay => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF), Color(0x1A000000)],
    stops: [0.0, 0.5, 1.0],
  );
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
//  DESIGN TOKEN HELPER CLASSES
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

class _Spacing {
  const _Spacing();
  double get xxs => 2.0;
  double get xs => 4.0;
  double get sm => 8.0;
  double get md => 16.0;
  double get lg => 24.0;
  double get xl => 32.0;
  double get xxl => 48.0;
  double get xxxl => 64.0;
  EdgeInsets get screenPadding => const EdgeInsets.symmetric(horizontal: 20, vertical: 16);
  EdgeInsets get cardPadding => const EdgeInsets.all(16);
  EdgeInsets get cardPaddingCompact => const EdgeInsets.all(12);
  EdgeInsets get listItemPadding => const EdgeInsets.symmetric(horizontal: 16, vertical: 12);
}

class _Radius {
  const _Radius();
  double get xs => 4.0;
  double get sm => 8.0;
  double get md => 12.0;
  double get lg => 16.0;
  double get xl => 20.0;
  double get xxl => 24.0;
  double get full => 999.0;
  BorderRadius get smAll => BorderRadius.circular(sm);
  BorderRadius get mdAll => BorderRadius.circular(md);
  BorderRadius get lgAll => BorderRadius.circular(lg);
  BorderRadius get xlAll => BorderRadius.circular(xl);
  BorderRadius get xxlAll => BorderRadius.circular(xxl);
  BorderRadius get circular => BorderRadius.circular(full);
}

class _Shadows {
  const _Shadows();
  List<BoxShadow> get none => [];

  /// Neumorphic raised
  List<BoxShadow> get neuUp => const [
    BoxShadow(color: Color(0x80000000), offset: Offset(8, 8), blurRadius: 16),
    BoxShadow(color: Color(0x0BFFFFFF), offset: Offset(-8, -8), blurRadius: 16),
  ];

  /// Neumorphic small raised
  List<BoxShadow> get neuSm => const [
    BoxShadow(color: Color(0x80000000), offset: Offset(4, 4), blurRadius: 10),
    BoxShadow(color: Color(0x0BFFFFFF), offset: Offset(-4, -4), blurRadius: 10),
  ];

  /// Neumorphic pressed / inset (simulated — no actual inset shadows)
  List<BoxShadow> get neuDown => const [];

  /// Clay button shadow (outer only — inner glow via gradient overlay)
  List<BoxShadow> get neuBtn => const [
    BoxShadow(color: Color(0x80000000), offset: Offset(6, 6), blurRadius: 14),
    BoxShadow(color: Color(0x0BFFFFFF), offset: Offset(-4, -4), blurRadius: 10),
  ];

  // Legacy aliases
  List<BoxShadow> get sm => neuSm;
  List<BoxShadow> get md => neuUp;
  List<BoxShadow> get lg => neuUp;
  List<BoxShadow> get xl => neuUp;

  List<BoxShadow> get primaryGlow => [
    BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.30), blurRadius: 20, offset: const Offset(0, 6), spreadRadius: -4),
  ];
}

class _Gradients {
  const _Gradients();

  LinearGradient get primary => const LinearGradient(
    colors: [AppTheme.primaryColor, AppTheme.primaryLight], begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  LinearGradient get accent => const LinearGradient(
    colors: [AppTheme.accentColor, AppTheme.accentLight], begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  LinearGradient get surface => const LinearGradient(
    colors: [AppTheme.surfaceColor, AppTheme.cardColor], begin: Alignment.topCenter, end: Alignment.bottomCenter,
  );
  LinearGradient get dark => const LinearGradient(
    colors: [AppTheme.backgroundColor, AppTheme.deepColor], begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  LinearGradient get clayOverlay => const LinearGradient(
    begin: Alignment.topCenter, end: Alignment.bottomCenter,
    colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF), Color(0x1A000000)],
    stops: [0.0, 0.5, 1.0],
  );
  LinearGradient get shimmer => LinearGradient(
    colors: [AppTheme.surfaceVariant, AppTheme.surfaceVariant.withValues(alpha: 0.5), AppTheme.surfaceVariant],
    stops: const [0.0, 0.5, 1.0], begin: const Alignment(-1.5, 0), end: const Alignment(1.5, 0),
  );
  LinearGradient get fadeDown => LinearGradient(
    colors: [Colors.transparent, AppTheme.backgroundColor.withValues(alpha: 0.8), AppTheme.backgroundColor],
    begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.0, 0.6, 1.0],
  );
}
