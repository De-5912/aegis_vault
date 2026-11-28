import 'package:flutter/material.dart';

class ObsidianTokens {
  // Primary Obsidian Dark Palette
  static const Color obsidian = Color(0xFF08090D);
  static const Color midnight = Color(0xFF101218);
  static const Color graphite = Color(0xFF1A1D26);
  static const Color slateBorder = Color(0xFF2E3342);

  // Accent Colors
  static const Color imperialViolet = Color(0xFF8B5CF6);
  static const Color royalViolet = Color(0xFF6D28D9);
  static const Color antiqueGold = Color(0xFFC9A86A);
  static const Color platinum = Color(0xFFE5E7EF);
  static const Color mutedSilver = Color(0xFF9298A8);

  // Semantic Colors
  static const Color emeraldSuccess = Color(0xFF10B981);
  static const Color amberWarning = Color(0xFFF59E0B);
  static const Color crimsonError = Color(0xFFEF4444);
  static const Color sapphireInfo = Color(0xFF3B82F6);

  // Design Radii
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 16.0;
  static const double radiusLarge = 24.0;
  static const double radiusCircular = 999.0;

  // Gradients
  static const LinearGradient violetGradient = LinearGradient(
    colors: [imperialViolet, royalViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFE6C887), antiqueGold, Color(0xFF9A7B3E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [graphite, midnight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
