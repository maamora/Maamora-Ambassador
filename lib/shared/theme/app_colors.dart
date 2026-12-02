import 'package:flutter/material.dart';

/// Palette centralisée — ne pas coder de couleurs en dur (Color(0xFF...))
/// directement dans vos écrans, utilisez ces constantes pour rester cohérent.
class AppColors {
  AppColors._();

  // ── Brand tokens ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFFfb7701); // Maamora orange
  static const Color secondary = Color(0xFF16273D); // navy (app-design)

  // ── Background & surface ──────────────────────────────────────────────────
  // Pure white everywhere, per the Maamora wireframe review.
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFFFFFFF);
  static const Color surfaceContainerHigh = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(
    0xFFF6F5F3,
  ); // light input fill

  // ── Text / on-surface tokens ───────────────────────────────────────────────
  static const Color onBackground = Color(0xFF16273D);
  static const Color onSurface = Color(0xFF16273D);
  static const Color onSurfaceVariant = Color(0xFF6B7486);
  static const Color onPrimaryContainer = Color(0xFFFFFFFF);

  // ── CTA ────────────────────────────────────────────────────────────────────
  static const Color primaryContainer = Color(0xFFfb7701); // orange CTA

  // Accessible companions (WCAG AA on white). The brand orange is only 2.7:1
  // on white, so SMALL orange text uses [primaryText] (4.6:1) and secondary
  // grey text uses [textMuted] (4.5:1+). Brand colors themselves are unchanged.
  static const Color primaryText = Color(0xFFBD5901);
  static const Color textMuted = Color(0xFF5A6373);

  // ── Border ─────────────────────────────────────────────────────────────────
  static const Color cardBorder = Color(0xFFEFEDE8);
  static const Color outlineVariant = Color(0xFFE1DED8);

  // ── Tier colors ────────────────────────────────────────────────────────────
  static const Color tierBronze = Color(0xFFCD7F32);
  static const Color tierSilver = Color(0xFFB0B0B8);
  static const Color tierGold = Color(0xFFD4AF37);
  static const Color tierPlatinum = Color(0xFF7DE3E8);

  // ── Status ─────────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF178A5A);
  static const Color error = Color(0xFFB3261E);
  static const Color errorContainer = Color(0xFFFFF1F1);

  // ── Accent containers ──────────────────────────────────────────────────────
  static const Color secondaryContainer = Color(0xFFFCEBC9);
  static const Color tertiary = Color(0xFF178A5A);
  static const Color tertiaryContainer = Color(0xFFE6F5EE);
  static const Color onTertiaryContainer = Color(0xFF0F5C3C);
}
