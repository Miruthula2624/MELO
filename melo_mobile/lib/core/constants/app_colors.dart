import 'package:flutter/material.dart';

/// Comprehensive color system for MELO's luminous, cosmic music visual identity.
class AppColors {
  AppColors._();

  // --- Luminous Primary & Accent Palette ---
  static const Color electricViolet = Color(0xFF8A2BE2);
  static const Color vibrantPurple = Color(0xFF7000FF);
  static const Color lavenderGlow = Color(0xFFB57EDC);
  static const Color neonPink = Color(0xFFFF2A85);
  static const Color magentaGlow = Color(0xFFE024C3);
  static const Color electricBlue = Color(0xFF0075FF);
  static const Color luminousCyan = Color(0xFF00E5FF);
  static const Color warmCoral = Color(0xFFFF6B6B);
  static const Color amberGlow = Color(0xFFFFB300);

  // --- Theme Mapping Aliases ---
  static const Color primary = Color(0xFF8B5CF6); // Vibrant Purple / Violet
  static const Color onPrimary = Colors.white;
  static const Color primaryContainer = Color(0xFF2E1A47);
  static const Color onPrimaryContainer = Color(0xFFE0CFFC);
  static const Color secondary = Color(0xFFEC4899); // Pink Accent
  static const Color accent = Color(0xFF06B6D4); // Cyan Accent
  static const Color activePlayer = Color(0xFFC084FC); // Soft glowing purple for playback
  static const Color unavailable = Color(0xFF6B7280);

  // --- Dark Mode Foundation (Cosmic Navy / Purple-Black) ---
  static const Color darkBackground = Color(0xFF0A0714);
  static const Color darkSurface = Color(0xFF130E24);
  static const Color darkSurfaceVariant = Color(0xFF1F1838);
  static const Color darkCard = Color(0xFF19122E);
  static const Color darkBorder = Color(0x33A78BFA);

  // --- AMOLED Pure Black ---
  static const Color amoledBackground = Color(0xFF000000);
  static const Color amoledSurface = Color(0xFF0D0A14);
  static const Color amoledSurfaceVariant = Color(0xFF161122);
  static const Color amoledCard = Color(0xFF0F0B18);

  // --- Light Mode Foundation (Soft Lavender / Pure White) ---
  static const Color lightBackground = Color(0xFFF7F5FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEDE8F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0x228B5CF6);

  // --- Signature MELO Gradients ---
  static const LinearGradient meloPrimaryGradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFFC026D3), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient meloWaveformGradient = LinearGradient(
    colors: [Color(0xFF00E5FF), Color(0xFF8B5CF6), Color(0xFFFF2A85)],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );

  static const LinearGradient meloCosmicCardGradient = LinearGradient(
    colors: [Color(0x307C3AED), Color(0x15EC4899), Color(0x1000E5FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient meloNowPlayingGradient = LinearGradient(
    colors: [Color(0xFF1E1035), Color(0xFF0A0714)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient meloGlassGradient = LinearGradient(
    colors: [Color(0x20FFFFFF), Color(0x0AFFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
