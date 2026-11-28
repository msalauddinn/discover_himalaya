import 'package:flutter/material.dart';

/// Centralized color palette for Discover Himalaya: Misty Highlands theme.
///
/// Nature-inspired visual identity based on Darjeeling and North Bengal landscapes.
class AppColors {
  const AppColors._();

  // ==========================================
  // PRIMARY COLOURS
  // ==========================================
  /// Deep Forest (#172D27) - Main application background & surfaces.
  static const Color deepForest = Color(0xFF172D27);

  /// Mountain Pine (#29483A) - Secondary backgrounds, cards & containers.
  static const Color mountainPine = Color(0xFF29483A);

  /// Himalayan Green (#52745B) - Primary buttons, selected states & success checkpoints.
  static const Color himalayanGreen = Color(0xFF52745B);

  /// Misty Sage (#A9BDA5) - Secondary labels, icons & subtle highlights.
  static const Color mistySage = Color(0xFFA9BDA5);

  // ==========================================
  // LANDSCAPE COLOURS
  // ==========================================
  /// Mountain Mist (#718C83) - Outlines, borders and dividers.
  static const Color mountainMist = Color(0xFF718C83);

  /// Cloud Grey (#C5D0C3) - Body text on dark backgrounds.
  static const Color cloudGrey = Color(0xFFC5D0C3);

  /// Warm Sand (#D5C8A8) - Secondary decorative elements.
  static const Color warmSand = Color(0xFFD5C8A8);

  /// Sunlit Cream (#E8DDBF) - Light information cards.
  static const Color sunlitCream = Color(0xFFE8DDBF);

  // ==========================================
  // GAMING ACCENTS
  // ==========================================
  /// Golden Sun (#D6AA58) - XP, rewards, achievements & important highlights.
  static const Color goldenSun = Color(0xFFD6AA58);

  /// Terracotta (#C47755) - Warnings, errors and special alerts.
  static const Color terracotta = Color(0xFFC47755);

  /// Fog White (#F3F1E8) - Main headings & text on primary/dark surfaces.
  static const Color fogWhite = Color(0xFFF3F1E8);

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
  static final Color subtleBorder = mountainMist.withValues(alpha: 0.25);

  /// Subtle divider with reduced opacity.
  static final Color subtleDivider = mountainMist.withValues(alpha: 0.20);
}
