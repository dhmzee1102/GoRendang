import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Dapur Editorial design system tokens & themes.
///
/// Design Read:
/// Malaysian home-cooking & recipe manager app for everyday mobile and desktop
/// cooks, in a warm "Dapur Editorial" culinary magazine style,
/// dial ENERGY 2 / RHYTHM 2 / MOTION 1.
///
/// Written decision reasons (R-31):
/// - Palette: Warm coconut-cream (#FAF6F0) and roasted-kuali (#161311) surfaces
///   paired with a single Rempah Terracotta (#A84B1D) action accent and Pandan
///   (#1E5631 / #A8E5BE) quick-prep badge, all verified >= 5.69:1 WCAG AA.
/// - Typography: Fraunces serif gives Malaysian dish titles editorial warmth;
///   Plus Jakarta Sans keeps fractions, quantities, and bilingual steps legible.
/// - Radii: 16px cards, 10px controls, 6px metadata tags establish hierarchy
///   without making every element pill-shaped.
/// - Elevation: Hairline borders ground recipe cards on the page; soft shadow
///   is reserved strictly for floating hero controls and modal sheets.
class DapurColors {
  DapurColors._();

  // Light surfaces
  static const lightBg = Color(0xFFFAF6F0); // Coconut Cream
  static const lightSurface = Color(0xFFFFFFFF); // Pure Chalk
  static const lightSubtle = Color(0xFFEFE7DC); // Warm Sand
  static const lightBorder = Color(0xFFE2D8CB);
  static const lightText = Color(0xFF1F1A17); // 16.01:1 on lightBg
  static const lightMuted = Color(0xFF5C5149); // 7.15:1 on lightBg

  // Dark surfaces
  static const darkBg = Color(0xFF161311); // Roasted Kuali
  static const darkSurface = Color(0xFF221E1A); // Warm Charcoal
  static const darkSubtle = Color(0xFF2E2823); // Toasted Husk
  static const darkBorder = Color(0xFF38302A);
  static const darkText = Color(0xFFF5EFEA); // 16.22:1 on darkBg
  static const darkMuted = Color(0xFFBFB3A8); // 8.06:1 on darkSurface

  // Accents (WCAG AA verified)
  static const terracotta = Color(0xFFA84B1D); // 5.69:1 with white text
  static const terracottaTextLight = Color(0xFF9E4318); // 5.97:1 on lightBg
  static const terracottaTextDark = Color(0xFFF08C5B); // 6.78:1 on darkSurface

  // Semantic Pandan leaf (Quick / Easy indicator)
  static const pandanBgLight = Color(0xFFE6F2EA);
  static const pandanFgLight = Color(0xFF1E5631); // 7.51:1
  static const pandanBgDark = Color(0xFF183523);
  static const pandanFgDark = Color(0xFFA8E5BE); // 9.30:1
}

class DapurRadii {
  DapurRadii._();

  static const double card = 16;
  static const double control = 10;
  static const double tag = 6;
}

class DapurBreakpoints {
  DapurBreakpoints._();

  /// Compact phone layout (< 640px): bottom bar, 1-column feed.
  static const double tablet = 640;

  /// Medium tablet / small laptop (640..1023px): compact rail, 2-column grid.
  /// Wide desktop (>= 1024px): extended sidebar rail, 3-to-4 column grid & 2-pane detail.
  static const double desktop = 1024;
}

extension DapurContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get surfaceBg => isDark ? DapurColors.darkBg : DapurColors.lightBg;
  Color get cardBg => isDark ? DapurColors.darkSurface : DapurColors.lightSurface;
  Color get subtleBg => isDark ? DapurColors.darkSubtle : DapurColors.lightSubtle;
  Color get hairline => isDark ? DapurColors.darkBorder : DapurColors.lightBorder;
  Color get ink => isDark ? DapurColors.darkText : DapurColors.lightText;
  Color get mutedInk => isDark ? DapurColors.darkMuted : DapurColors.lightMuted;
  Color get accentInk =>
      isDark ? DapurColors.terracottaTextDark : DapurColors.terracottaTextLight;
  Color get pandanBg =>
      isDark ? DapurColors.pandanBgDark : DapurColors.pandanBgLight;
  Color get pandanFg =>
      isDark ? DapurColors.pandanFgDark : DapurColors.pandanFgLight;
}

class DapurTheme {
  DapurTheme._();

  static TextStyle display(
    BuildContext context, {
    double size = 26,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double height = 1.2,
  }) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      color: color ?? context.ink,
      height: height,
    );
  }

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? DapurColors.darkBg : DapurColors.lightBg;
    final surface = dark ? DapurColors.darkSurface : DapurColors.lightSurface;
    final subtle = dark ? DapurColors.darkSubtle : DapurColors.lightSubtle;
    final border = dark ? DapurColors.darkBorder : DapurColors.lightBorder;
    final ink = dark ? DapurColors.darkText : DapurColors.lightText;
    final muted = dark ? DapurColors.darkMuted : DapurColors.lightMuted;

    final baseScheme = ColorScheme.fromSeed(
      seedColor: DapurColors.terracotta,
      brightness: brightness,
      primary: DapurColors.terracotta,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: ink,
      surfaceContainerHighest: subtle,
    );

    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    ).apply(
      bodyColor: ink,
      displayColor: ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: bg,
      cardColor: surface,
      dividerColor: border,
      textTheme: baseText,
      focusColor: DapurColors.terracotta.withValues(alpha: 0.22),
      hoverColor: DapurColors.terracotta.withValues(alpha: 0.08),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: DapurColors.terracotta,
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DapurRadii.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark
              ? DapurColors.terracottaTextDark
              : DapurColors.terracottaTextLight,
          minimumSize: const Size(44, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: border, width: 1.2),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DapurRadii.control),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: GoogleFonts.plusJakartaSans(color: muted, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DapurRadii.control),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DapurRadii.control),
          borderSide: BorderSide(
            color: dark ? DapurColors.terracottaTextDark : DapurColors.terracotta,
            width: 2,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DapurRadii.card),
          side: BorderSide(color: border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? DapurColors.lightSurface : DapurColors.lightText,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: dark ? DapurColors.lightText : DapurColors.lightSurface,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DapurRadii.control),
        ),
      ),
    );
  }
}

/// Enables mouse, touch, and trackpad drag scrolling across horizontal strips on Web.
class DapurScrollBehavior extends MaterialScrollBehavior {
  const DapurScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
