import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

/// Farby a písma z návrhu (`tokens.json`).
abstract final class Palette {
  static const ink = Color(0xFF23112F);
  static const tomato = Color(0xFFFF6A48);
  static const mint = Color(0xFF58D3A0);
  static const mustard = Color(0xFFFFC23D);
  static const hillGreen = Color(0xFF1F8F66);
  static const pink = Color(0xFFFFC4DA);
  static const sky = Color(0xFF8CC8FF);
  static const proteinBlue = Color(0xFF3D8BE8);

  static const tomatoTint = Color(0xFFFFE4DC);
  static const mustardTint = Color(0xFFFFF0CC);
  static const mintTint = Color(0xFFD6F5E7);
  static const skyTint = Color(0xFFE4F1FF);
  static const field = Color(0xFFF6F0F9);
  static const divider = Color(0xFFEFE6F2);

  /// Pôvod hodnôt jedla.
  static const labelTint = Color(0xFFBFE1FF);
  static const tableTint = Color(0xFFE9DFF0);
  static const askedTint = Color(0xFFFFD9CF);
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

final outlined = OutlinedButton.styleFrom(
  minimumSize: const Size.fromHeight(50),
  foregroundColor: Palette.ink,
  side: const BorderSide(color: Palette.ink, width: 2),
);

/// Biele okrúhle tlačidlo z hlavičiek.
class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, this.label, this.onPressed, {this.size = 44, super.key});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    style: IconButton.styleFrom(
      fixedSize: Size.square(size),
      backgroundColor: Colors.white,
      foregroundColor: Palette.ink,
    ),
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: size * 0.5),
  );
}

/// Upozornenie s nepovinnou akciou.
class Notice extends StatelessWidget {
  const Notice(this.text, {this.action, this.onAction, this.onClose, super.key});

  final String text;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
    decoration: BoxDecoration(color: Palette.mustardTint, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(text, style: body(15, weight: 600))),
            if (onClose != null)
              IconButton(onPressed: onClose, tooltip: tr('Preskočiť'), icon: const Icon(Icons.close_rounded)),
          ],
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(action!, style: body(15, weight: 700)),
          ),
      ],
    ),
  );
}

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
