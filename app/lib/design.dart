import 'package:flutter/material.dart';

/// Farby a písma z návrhu (`tokens.json`).
abstract final class Palette {
  static const ink = Color(0xFF23112F);
  static const tomato = Color(0xFFFF6A48);
  static const mint = Color(0xFF58D3A0);
  static const mustard = Color(0xFFFFC23D);
  static const hillGreen = Color(0xFF1F8F66);

  static const tomatoTint = Color(0xFFFFE4DC);
  static const mustardTint = Color(0xFFFFF0CC);
  static const mintTint = Color(0xFFD6F5E7);
  static const skyTint = Color(0xFFE4F1FF);
  static const field = Color(0xFFF6F0F9);
}

/// Nadpisy a čísla.
TextStyle display(double size, {int weight = 700}) => TextStyle(
  fontFamily: 'Bricolage Grotesque',
  fontVariations: [FontVariation('wght', weight.toDouble())],
  fontSize: size,
  letterSpacing: size >= 26 ? -0.03 * size : 0,
  color: Palette.ink,
);

/// Texty a tlačidlá.
TextStyle body(double size, {int weight = 500}) => TextStyle(
  fontFamily: 'Figtree',
  fontVariations: [FontVariation('wght', weight.toDouble())],
  fontSize: size,
  color: Palette.ink,
);

/// Iba hlášky postáv, podľa písma používateľ pozná, kto hovorí.
const voice = TextStyle(
  fontFamily: 'Playfair Display',
  fontStyle: FontStyle.italic,
  fontVariations: [FontVariation('wght', 600)],
  fontSize: 20,
  height: 1.3,
  color: Palette.ink,
);

ThemeData befittingTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.mint,
    primary: Palette.ink,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Palette.ink,
  ),
  scaffoldBackgroundColor: Colors.white,
  fontFamily: 'Figtree',
);
