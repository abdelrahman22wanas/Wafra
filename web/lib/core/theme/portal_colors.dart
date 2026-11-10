import 'package:flutter/material.dart';

/// Wafra brand palette for the admin portal.
///
/// These values are copied from the mobile app's theme. The portal does not
/// import application code, so this is the single source of portal colours.
class PortalColors {
  const PortalColors._();

  // Brand
  static const Color pine = Color(0xFF0E4D45);
  static const Color pineDeep = Color(0xFF08302B);
  static const Color signal = Color(0xFF1FB37A);
  static const Color onSignal = Color(0xFF04261A);

  // Neutrals
  static const Color background = Color(0xFFF6F8F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF12201D);
  static const Color muted = Color(0xFF5B6B67);
  static const Color border = Color(0xFFDCE5E2);

  // Status accents (icons and borders)
  static const Color amber = Color(0xFFE8A33D);
  static const Color red = Color(0xFFC8453B);
  static const Color unconfirmedAccent = Color(0xFF8A9A96);

  // Status pill backgrounds and text (4.5:1 or better)
  static const Color statusInBg = Color(0xFFE3F4EC);
  static const Color statusInText = Color(0xFF0E7A52);
  static const Color statusLowBg = Color(0xFFFBEBCF);
  static const Color statusLowText = Color(0xFF8A5A0B);
  static const Color statusOutBg = Color(0xFFF7DAD6);
  static const Color statusOutText = Color(0xFF9B2E25);
  static const Color statusUnconfirmedBg = Color(0xFFECEFEE);
  static const Color statusUnconfirmedText = Color(0xFF5B6B67);

  // Banners
  static const Color warningBg = Color(0xFFFBEBCF);
  static const Color warningText = Color(0xFF8A5A0B);
  static const Color infoBg = Color(0xFFE6F0F8);
  static const Color infoText = Color(0xFF1F4E79);
}
