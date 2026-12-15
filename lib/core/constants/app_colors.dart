import 'package:material_ui/material_ui.dart';

/// Core brand and semantic colour palette for INDIYAFLIX.
class AppColors {
  AppColors._();

  // Dark Mode Palette (Primary Design Direction)
  static const Color primaryBg = Color(0xFF080B12);
  static const Color secondaryBg = Color(0xFF111722);
  static const Color cardBg = Color(0xFF18212E);
  static const Color elevatedSurface = Color(0xFF1E293B);
  static const Color borderDark = Color(0xFF263244);

  // Brand Accents
  static const Color primaryAccent = Color(0xFFE50914);
  static const Color primaryAccentDark = Color(0xFFB80710);
  static const Color primaryAccentSoft = Color(0x33E50914);
  static const Color secondaryAccent = Color(0xFFF5C518);
  static const Color secondaryAccentSoft = Color(0x29F5C518);

  // Text
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFA5ADBA);
  static const Color mutedText = Color(0xFF6B7688);

  // Semantic
  static const Color success = Color(0xFF22C55E);
  static const Color successSoft = Color(0x2922C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF38BDF8);

  // Light Mode Palette (Architectural Support)
  static const Color lightPrimaryBg = Color(0xFFF6F7FB);
  static const Color lightSecondaryBg = Color(0xFFFFFFFF);
  static const Color lightCardBg = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightPrimaryText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF475569);

  // Gradients
  static const LinearGradient redGradient = LinearGradient(
    colors: [Color(0xFFE50914), Color(0xFFB20710)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFF5C518), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient freeGradient = LinearGradient(
    colors: [Color(0xFF22C55E), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroOverlayGradient = LinearGradient(
    colors: [
      Color(0xCC080B12),
      Color(0x33080B12),
      Color(0x99080B12),
      Color(0xFF080B12),
    ],
    stops: [0.0, 0.35, 0.72, 1.0],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
