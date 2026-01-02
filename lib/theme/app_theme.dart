import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';

/// App design tokens provided as a ThemeExtension so they can be accessed
/// via Theme.of(context).extension<AppTheme>() and overridden per theme.
class AppTheme extends ThemeExtension<AppTheme> {
  // Spacing scale base (e.g., 8 means 4,8,12,16... multiples)
  final double baseSpacing;

  // Corner radii
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;

  // Shadows
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> fabShadow;

  // Border tokens
  final double borderWidth;
  final Color borderColor;

  // Typography tokens
  final TextStyle headingXL; // Jersey10 for page titles (50)
  final TextStyle headingLarge; // Jersey10 for main titles
  final TextStyle headingMedium; // Poppins bold for section headers
  final TextStyle headingSmall; // Poppins semi-bold for cards
  final TextStyle bodyLarge; // Poppins regular for primary text
  final TextStyle bodyMedium; // Poppins regular for secondary text
  final TextStyle bodySmall; // Poppins regular for captions
  final TextStyle labelLarge; // Poppins medium for buttons
  final TextStyle labelMedium; // Poppins medium for labels
  final TextStyle labelSmall; // Poppins regular for small labels

  const AppTheme({
    required this.baseSpacing,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.cardShadow,
    required this.fabShadow,
    required this.borderWidth,
    required this.borderColor,
    required this.headingXL,
    required this.headingLarge,
    required this.headingMedium,
    required this.headingSmall,
    required this.bodyLarge,
    required this.bodyMedium,
    required this.bodySmall,
    required this.labelLarge,
    required this.labelMedium,
    required this.labelSmall,
  });

  // Helper to get spacing multiples
  double spacing(double x) => baseSpacing * x;

  // Presets
  static AppTheme light() => AppTheme(
        baseSpacing: 8,
        radiusSm: 6,
        radiusMd: 12,
        radiusLg: 20,
        cardShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        fabShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
        borderWidth: 1,
        borderColor: const Color(0x11000000),
        // Typography for light theme
        headingXL: const TextStyle(
          fontFamily: 'Jersey10',
          fontSize: 50,
          fontWeight: FontWeight.w300,
          color: Colors.black,
        ),
        // Typography for light theme
        headingLarge: const TextStyle(
          fontFamily: 'Jersey10',
          fontSize: 80,
          color: Colors.black,
          fontWeight: FontWeight.w400,
        ),
        headingMedium: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
        headingSmall: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
        bodyLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: Colors.black,
        ),
        bodyMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Colors.black87,
        ),
        bodySmall: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: Colors.black54,
        ),
        labelLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.black,
        ),
        labelMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
        labelSmall: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.black54,
        ),
      );

  static AppTheme dark() => AppTheme(
        baseSpacing: 8,
        radiusSm: 6,
        radiusMd: 12,
        radiusLg: 20,
        cardShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
        fabShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.60),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
        borderWidth: 1,
        borderColor: const Color(0x22FFFFFF),
        // Typography for dark theme
        headingXL: const TextStyle(
          fontFamily: 'Jersey10',
          fontSize: 50,
          fontWeight: FontWeight.w300,
          color: Colors.white,
        ),
        // Typography for dark theme
        headingLarge: const TextStyle(
          fontFamily: 'Jersey10',
          fontSize: 80,
          color: Colors.white,
          fontWeight: FontWeight.w400,
        ),
        headingMedium: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        headingSmall: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        bodyLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: Colors.white,
        ),
        bodyMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Colors.white70,
        ),
        bodySmall: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: Colors.white60,
        ),
        labelLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        labelMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white70,
        ),
        labelSmall: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white60,
        ),
      );

  @override
  AppTheme copyWith({
    double? baseSpacing,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? fabShadow,
    double? borderWidth,
    Color? borderColor,
    TextStyle? headingXL,
    TextStyle? headingLarge,
    TextStyle? headingMedium,
    TextStyle? headingSmall,
    TextStyle? bodyLarge,
    TextStyle? bodyMedium,
    TextStyle? bodySmall,
    TextStyle? labelLarge,
    TextStyle? labelMedium,
    TextStyle? labelSmall,
  }) {
    return AppTheme(
      baseSpacing: baseSpacing ?? this.baseSpacing,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      cardShadow: cardShadow ?? this.cardShadow,
      fabShadow: fabShadow ?? this.fabShadow,
      borderWidth: borderWidth ?? this.borderWidth,
      borderColor: borderColor ?? this.borderColor,
      headingXL: headingXL ?? this.headingXL,
      headingLarge: headingLarge ?? this.headingLarge,
      headingMedium: headingMedium ?? this.headingMedium,
      headingSmall: headingSmall ?? this.headingSmall,
      bodyLarge: bodyLarge ?? this.bodyLarge,
      bodyMedium: bodyMedium ?? this.bodyMedium,
      bodySmall: bodySmall ?? this.bodySmall,
      labelLarge: labelLarge ?? this.labelLarge,
      labelMedium: labelMedium ?? this.labelMedium,
      labelSmall: labelSmall ?? this.labelSmall,
    );
  }

  @override
  ThemeExtension<AppTheme> lerp(ThemeExtension<AppTheme>? other, double t) {
    if (other is! AppTheme) return this;
    return AppTheme(
      baseSpacing: lerpDouble(baseSpacing, other.baseSpacing, t) ?? baseSpacing,
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t) ?? radiusSm,
      radiusMd: lerpDouble(radiusMd, other.radiusMd, t) ?? radiusMd,
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t) ?? radiusLg,
      cardShadow: other.cardShadow,
      fabShadow: other.fabShadow,
      borderWidth: lerpDouble(borderWidth, other.borderWidth, t) ?? borderWidth,
      borderColor: Color.lerp(borderColor, other.borderColor, t) ?? borderColor,
      headingXL: TextStyle.lerp(headingXL, other.headingXL, t) ?? headingXL,
      headingLarge:
          TextStyle.lerp(headingLarge, other.headingLarge, t) ?? headingLarge,
      headingMedium: TextStyle.lerp(headingMedium, other.headingMedium, t) ??
          headingMedium,
      headingSmall:
          TextStyle.lerp(headingSmall, other.headingSmall, t) ?? headingSmall,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t) ?? bodyLarge,
      bodyMedium: TextStyle.lerp(bodyMedium, other.bodyMedium, t) ?? bodyMedium,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t) ?? bodySmall,
      labelLarge: TextStyle.lerp(labelLarge, other.labelLarge, t) ?? labelLarge,
      labelMedium:
          TextStyle.lerp(labelMedium, other.labelMedium, t) ?? labelMedium,
      labelSmall: TextStyle.lerp(labelSmall, other.labelSmall, t) ?? labelSmall,
    );
  }

  static ThemeData get lightTheme {
    final lightColorScheme = ColorScheme.fromSeed(
      seedColor: Colors.black,
      brightness: Brightness.light,
    ).copyWith(
      primary: Colors.black,
      onPrimary: Colors.white,
      secondary: Colors.indigoAccent, // Electric Blue
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: Colors.black,
      surfaceContainerLowest: Colors.grey.shade50,
      surfaceContainerHighest: Colors.grey.shade100,
      primaryContainer: Colors.grey.shade200,
      onSurfaceVariant: Colors.grey.shade700,
      outline: Colors.grey.shade300,
    );

    return ThemeData(
      colorScheme: lightColorScheme,
      useMaterial3: true,
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: lightColorScheme.surface,
      cardColor: lightColorScheme.surfaceContainerLowest,
      shadowColor: Colors.black,
      iconTheme: IconThemeData(color: lightColorScheme.onSurfaceVariant),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
          foregroundColor: lightColorScheme.onSurface,
        ),
      ),
      cardTheme: CardTheme(
        color: lightColorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: lightColorScheme.outline, width: 1),
        ),
        elevation: 0, // Removed shadow for cleaner look
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: lightColorScheme.primary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        labelStyle: TextStyle(color: lightColorScheme.onSurfaceVariant),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightColorScheme.onSurface,
          side: BorderSide(color: lightColorScheme.outline, width: 1.2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lightColorScheme.primary,
          foregroundColor: lightColorScheme.onPrimary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          // Using Jersey10 for Buttons for that retro feel
          textStyle: const TextStyle(
            fontFamily: 'Jersey10',
            fontSize: 20,
            fontWeight: FontWeight.w400,
          ),
          elevation: 2,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: lightColorScheme.onSurfaceVariant,
        textColor: lightColorScheme.onSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightColorScheme.surface,
        indicatorColor: lightColorScheme.secondary.withOpacity(0.1),
        indicatorShape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: lightColorScheme.primary,
            );
          }
          return GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: lightColorScheme.onSurfaceVariant,
          );
        }),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: lightColorScheme.surface,
        foregroundColor: lightColorScheme.onSurface,
        iconTheme: IconThemeData(color: lightColorScheme.onSurface),
        elevation: 0,
        centerTitle: true,
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppTheme.light().copyWith(
            radiusMd: 16,
            radiusLg: 24,
            baseSpacing: 8,
            cardShadow: [], // Clear custom shadows
            borderWidth: 1.0,
            borderColor: lightColorScheme.outline),
      ],
    );
  }

  static ThemeData get darkTheme {
    final darkColorScheme = ColorScheme.fromSeed(
      seedColor: Colors.white,
      brightness: Brightness.dark,
    ).copyWith(
      primary: Colors.white,
      onPrimary: Colors.black,
      secondary: Colors.cyanAccent, // Neon Cyan
      onSecondary: Colors.black,
      surface: Colors.black,
      onSurface: Colors.white,
      surfaceContainerLowest: Colors.grey.shade900,
      surfaceContainerHighest: Colors.black,
      primaryContainer: Colors.grey.shade800,
      onSurfaceVariant: Colors.grey.shade400,
      outline: Colors.grey.shade800,
    );

    return ThemeData(
      colorScheme: darkColorScheme,
      useMaterial3: true,
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: darkColorScheme.surface,
      cardColor: darkColorScheme.surfaceContainerLowest,
      shadowColor: Colors.white.withOpacity(0.1),
      iconTheme: IconThemeData(color: darkColorScheme.onSurfaceVariant),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
          foregroundColor: darkColorScheme.onSurface,
        ),
      ),
      cardTheme: CardTheme(
        color: darkColorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: darkColorScheme.outline, width: 1),
        ),
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.shade900,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: darkColorScheme.primary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        labelStyle: TextStyle(color: darkColorScheme.onSurfaceVariant),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkColorScheme.onSurface,
          side: BorderSide(color: darkColorScheme.outline, width: 1.2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: darkColorScheme.primary,
          foregroundColor: darkColorScheme.onPrimary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          textStyle: const TextStyle(
            fontFamily: 'Jersey10',
            fontSize: 20,
            fontWeight: FontWeight.w400,
          ),
          elevation: 2,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: darkColorScheme.onSurfaceVariant,
        textColor: darkColorScheme.onSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkColorScheme.surface,
        indicatorColor: darkColorScheme.secondary.withOpacity(0.2),
        indicatorShape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: darkColorScheme.primary,
            );
          }
          return GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: darkColorScheme.onSurfaceVariant,
          );
        }),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkColorScheme.surface,
        foregroundColor: darkColorScheme.onSurface,
        iconTheme: IconThemeData(color: darkColorScheme.onSurface),
        elevation: 0,
        centerTitle: true,
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppTheme.dark().copyWith(
          radiusMd: 16,
          radiusLg: 24,
          baseSpacing: 8,
          cardShadow: [],
          borderWidth: 1.0,
          borderColor: darkColorScheme.outline,
        ),
      ],
    );
  }
}

extension AppThemeContext on BuildContext {
  AppTheme get tokens => Theme.of(this).extension<AppTheme>()!;
}
