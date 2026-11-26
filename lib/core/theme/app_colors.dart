import 'package:flutter/material.dart';

/// The color tokens of DESIGN.md §2. Views never hard-code a color: they read it from here.
abstract final class AppColors {
  static const bg = Color(0xFFEEF1F6);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF161B26);
  static const muted = Color(0xFF545C6B);
  static const line = Color(0xFFD9DFEA);
  static const primary = Color(0xFF2F5BD8);
  static const primaryText = Color(0xFF2247AE);
  static const primaryTint = Color(0xFFE3EAFB);
  static const deep = Color(0xFF1E3FA0);
  static const morning = Color(0xFFF2B33D);
  static const afternoon = Color(0xFFE9795A);
  static const night = Color(0xFF7A4FC4);
  static const alert = Color(0xFFC23A2E);
  static const alertTint = Color(0xFFFBE5E2);
  static const alertText = Color(0xFF8C2219);
  static const waiting = Color(0xFF8A5A00);
  static const waitingTint = Color(0xFFFCEFD2);

  /// The pending-row checkbox outline (DESIGN.md §5).
  static const checkbox = Color(0xFFAEB6C6);

  /// Skeleton blocks while a screen loads or has no connection (design/screens/14).
  static const skeleton = Color(0xFFDFE4EC);

  /// The one shadow for cards and floating things: 0 6 20 rgba(22,27,38,0.06).
  static const shadow = <BoxShadow>[BoxShadow(color: Color(0x0F161B26), offset: Offset(0, 6), blurRadius: 20)];

  /// Member avatar backgrounds, in order (design/screens/05: blue, sand, lavender).
  static const avatars = <Color>[Color(0xFFCFDCF7), Color(0xFFF6DDB0), Color(0xFFDCD3F0), Color(0xFFF7D3C8)];
}
