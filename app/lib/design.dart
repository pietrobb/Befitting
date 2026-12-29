import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Farby a písma z návrhu (`tokens.json`). Tmavý vzhľad má tie isté odtiene stmavené, výrazné farby zostávajú.
abstract final class Palette {
  /// Či je appka práve tmavá. Prepína sa cez [useLook].
  static final look = ValueNotifier(false);
  static bool get dark => look.value;

  static Color _of(int light, int dark) => Color(look.value ? dark : light);

  // Výrazné plochy a značky, v oboch vzhľadoch rovnaké. Text na nich je [onAccent].
  static const tomato = Color(0xFFFF6A48);
  static const mint = Color(0xFF58D3A0);
  static const mustard = Color(0xFFFFC23D);
  static const pink = Color(0xFFFFC4DA);
  static const sky = Color(0xFF8CC8FF);
  static const proteinBlue = Color(0xFF3D8BE8);
  static const onAccent = Color(0xFF23112F);

  /// Text a ikony, aj podklad vybranej voľby. Na takom podklade je text [onInk].
  static Color get ink => _of(0xFF23112F, 0xFFF4ECF8);
  static Color get onInk => _of(0xFFFFFFFF, 0xFF23112F);
  static Color get hillGreen => _of(0xFF1F8F66, 0xFF35B384);

  /// Karty a spodné časti obrazoviek.
  static Color get surface => _of(0xFFFFFFFF, 0xFF1C1326);

  /// Tmavá plocha s bielym textom.
  static Color get panel => _of(0xFF23112F, 0xFF3D2A50);
  static Color get bar => _of(0xFF23112F, 0xFF120A19);

  // Pozadia obrazoviek.
  static Color get tomatoPage => _of(0xFFFF6A48, 0xFF66291A);
  static Color get mintPage => _of(0xFF58D3A0, 0xFF174936);
  static Color get mustardPage => _of(0xFFFFC23D, 0xFF513A09);
  static Color get pinkPage => _of(0xFFFFC4DA, 0xFF5B2C45);
  static Color get skyPage => _of(0xFF8CC8FF, 0xFF1C4166);
  static Color get mustardSoft => _of(0xFFFFE29E, 0xFF6B4F16);
  static Color get pinkSoft => _of(0xFFFFE6F0, 0xFF77425E);

  static Color get tomatoTint => _of(0xFFFFE4DC, 0xFF4A271F);
  static Color get mustardTint => _of(0xFFFFF0CC, 0xFF433512);
  static Color get mintTint => _of(0xFFD6F5E7, 0xFF1D3D31);
  static Color get skyTint => _of(0xFFE4F1FF, 0xFF1D344D);
  static Color get field => _of(0xFFF6F0F9, 0xFF2B2038);
  static Color get divider => _of(0xFFEFE6F2, 0xFF44354F);
  static Color get clocheRing => _of(0xFFF3E3EE, 0xFF3B2B47);

  /// Pôvod hodnôt jedla.
  static Color get labelTint => _of(0xFFBFE1FF, 0xFF21456A);
  static Color get tableTint => _of(0xFFE9DFF0, 0xFF3E3050);
  static Color get askedTint => _of(0xFFFFD9CF, 0xFF5E2D21);

  /// Vrstevnice okolo trasy od vonkajšej, posledná je lem samej čiary.
  static List<Color> get contours => [
    _of(0xFF7BE0B6, 0xFF1D5640),
    _of(0xFFA5EDCE, 0xFF23654B),
    _of(0xFFD6F8E9, 0xFF2A7558),
    _of(0xFFFFFFFF, 0xFFE4F7EE),
  ];

  /// Hodiny a ikony telefónu nad obrazovkou.
  static SystemUiOverlayStyle get overlay => dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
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
TextStyle get voice => TextStyle(
  fontFamily: 'Playfair Display',
  fontStyle: FontStyle.italic,
  fontVariations: const [FontVariation('wght', 600)],
  fontSize: 20,
  height: 1.3,
  color: Palette.ink,
);

ButtonStyle get outlined => OutlinedButton.styleFrom(
  minimumSize: const Size.fromHeight(50),
  foregroundColor: Palette.ink,
  side: BorderSide(color: Palette.ink, width: 2),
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
      backgroundColor: Palette.surface,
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

ThemeData befittingTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: Palette.mint,
    brightness: Palette.dark ? Brightness.dark : Brightness.light,
    primary: Palette.ink,
    onPrimary: Palette.onInk,
    surface: Palette.surface,
    onSurface: Palette.ink,
  );
  return ThemeData(
    // Dialógy by inak boli tmavozelené.
    colorScheme: !Palette.dark
        ? colors
        : colors.copyWith(
            surfaceContainerLow: Palette.field,
            surfaceContainer: Palette.field,
            surfaceContainerHigh: Palette.field,
            surfaceContainerHighest: Palette.tableTint,
          ),
    textSelectionTheme: Palette.dark ? TextSelectionThemeData(selectionColor: Palette.labelTint) : null,
    scaffoldBackgroundColor: Palette.surface,
    fontFamily: 'Figtree',
  );
}
