import 'package:material_ui/material_ui.dart';

/// Centralized color palette for Discover Himalaya.
///
/// Modern gamified dark-expedition palette: deep alpine obsidian surfaces,
/// electric emerald quest actions, glacial cyan-mint highlights, and vivid
/// amber gold XP & timer accents.
class AppColors {
  const AppColors._();

  // ==========================================
  // PRIMARY SURFACES & QUEST COLOURS
  // ==========================================
  /// Deep Alpine Night (#0B1118) - Main application background & canvas.
  static const Color deepForest = Color(0xFF0B1118);

  /// Slate Peak (#141F2B) - Primary cards, dialogs & HUD containers.
  static const Color mountainPine = Color(0xFF141F2B);

  /// Elevated Slate (#1B2A3A) - Highlighted cards, pills & input surfaces.
  static const Color elevatedSurface = Color(0xFF1B2A3A);

  /// Quest Emerald (#10B981) - Primary buttons, active states & success checkpoints.
  static const Color himalayanGreen = Color(0xFF10B981);

  /// Deep Quest Emerald (#059669) - Rich gradient end for primary CTAs.
  static const Color emeraldDeep = Color(0xFF059669);

  /// Glacial Mint (#5EEAD4) - Secondary labels, icons, HUD accents & highlights.
  static const Color mistySage = Color(0xFF5EEAD4);

  // ==========================================
  // LANDSCAPE & HUD NEUTRALS
  // ==========================================
  /// Alpine Steel (#4B647D) - Card borders, outlines and dividers.
  static const Color mountainMist = Color(0xFF4B647D);

  /// Silver Mist (#B8C7D6) - Crisp body text on dark backgrounds.
  static const Color cloudGrey = Color(0xFFB8C7D6);

  /// Warm Amber Tint (#FDE68A) - Soft gold secondary decorative text.
  static const Color warmSand = Color(0xFFFDE68A);

  /// Sunlit Cream (#FEF3C7) - Light highlight cards.
  static const Color sunlitCream = Color(0xFFFEF3C7);

  // ==========================================
  // GAMING ACCENTS
  // ==========================================
  /// Quest Gold (#FFB800) - XP, rewards, achievements & timer highlights.
  static const Color goldenSun = Color(0xFFFFB800);

  /// Crimson Coral (#FF5A5F) - Critical countdowns, errors & danger alerts.
  static const Color terracotta = Color(0xFFFF5A5F);

  /// Summit White (#F4F7FA) - Main headings & high-contrast text.
  static const Color fogWhite = Color(0xFFF4F7FA);

  /// Arcane Violet (#8B5CF6) - Subtle rarity & mystery accent.
  static const Color arcaneViolet = Color(0xFF8B5CF6);

  // ==========================================
  // SEMANTIC & FUNCTIONAL ALIASES
  // ==========================================
  /// Completed checkpoints & success states.
  static const Color success = himalayanGreen;

  /// Warnings and error alerts.
  static const Color warning = terracotta;

  /// XP, reward badges & timer highlights.
  static const Color rewardHighlight = goldenSun;

  /// Subtle border with reduced opacity.
  static final Color subtleBorder = mountainMist.withValues(alpha: 0.35);

  /// Subtle divider with reduced opacity.
  static final Color subtleDivider = mountainMist.withValues(alpha: 0.24);
}
