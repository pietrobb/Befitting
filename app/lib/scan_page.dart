import 'package:befitting_core/befitting_core.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'design.dart';
import 'tracking.dart';

/// Kód najbližšie k stredu obrazu, kde je zameriavací kríž. Bez rozmerov obrazu prvý kód.
Barcode? nearestToCenter(List<Barcode> codes, Size image) {
  Barcode? best;
  var bestDistance = double.infinity;
  final middle = image.center(Offset.zero);
  for (final b in codes) {
    if ((b.rawValue ?? '').trim().isEmpty) continue;
    if (image.isEmpty || b.corners.isEmpty) return best ?? b;
    final center = b.corners.reduce((a, o) => a + o) / b.corners.length.toDouble();
    final distance = (center - middle).distanceSquared;
    if (distance < bestDistance) {
      bestDistance = distance;
      best = b;
    }
  }
  return best;
}

/// Kód sa vezme, až keď naň používateľ chvíľu mieri. Náhodný záber vedľajšieho obalu sa tak nezapíše.
class AimHold {
  static const hold = Duration(milliseconds: 500);

  /// Kód mimo obrazu dlhšie než toto znamená, že sa už naň nemieri.
  static const stale = Duration(milliseconds: 700);

  String? _code;
  DateTime _since = DateTime(0);
  DateTime _seen = DateTime(0);

  bool lost(DateTime now) => _code != null && now.difference(_seen) > stale;

  /// `true` = na [code] sa mieri dosť dlho.
  bool see(String code, DateTime now) {
    if (code != _code || lost(now)) {
      _code = code;
      _since = now;
    }
    _seen = now;
    return now.difference(_since) >= hold;
  }

  void clear() => _code = null;
}

/// Čítačka čiarových kódov, vráti prečítaný kód. Prevzatá zo Stowmeshu (Apache-2.0, ten istý autor).
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA]);
  final _aim = AimHold();
  late final Timer _tick;
  Barcode? _aimed;
  Size _image = Size.zero;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!_aim.lost(DateTime.now())) return;
      _aim.clear();
      setState(() => _aimed = null);
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    _camera.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final b = nearestToCenter(capture.barcodes, capture.size);
    if (b == null || _done || !mounted) return;
    final code = b.rawValue!.trim();
    setState(() {
      _aimed = b;
      _image = capture.size;
    });
    if (!_aim.see(code, DateTime.now())) return;
    _done = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _camera,
          onDetect: _onDetect,
          placeholderBuilder: (_) => const ColoredBox(color: Colors.black),
          errorBuilder: (_, e) => _Problem(denied: e.errorCode == MobileScannerErrorCode.permissionDenied),
        ),
        ValueListenableBuilder(
          valueListenable: _camera,
          builder: (_, camera, _) => camera.isRunning
              ? IgnorePointer(child: CustomPaint(painter: _AimPainter(_aimed?.corners ?? const [], _image)))
              : const SizedBox(),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RoundButton(Icons.arrow_back_rounded, tr('Späť'), () => Navigator.pop(context)),
                    ValueListenableBuilder(
                      valueListenable: _camera,
                      builder: (_, camera, _) => switch (camera.torchState) {
                        TorchState.unavailable => const SizedBox(),
                        TorchState.on => RoundButton(Icons.flashlight_off_rounded, tr('Zhasnúť'), _camera.toggleTorch),
                        _ => RoundButton(Icons.flashlight_on_rounded, tr('Zasvietiť'), _camera.toggleTorch),
                      },
                    ),
                  ],
                ),
                const Spacer(),
                ValueListenableBuilder(
                  valueListenable: _camera,
                  builder: (_, camera, _) => camera.isRunning ? _hint() : const SizedBox(),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _hint() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    decoration: BoxDecoration(
      color: _aimed == null ? Colors.white : Palette.mint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      _aimed == null ? tr('Namierte krížik na čiarový kód.') : tr('Mám ho, chvíľu podržte.'),
      textAlign: TextAlign.center,
      style: body(16, weight: 700),
    ),
  );
}

class _Problem extends StatelessWidget {
  const _Problem({required this.denied});

  final bool denied;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Notice(
            denied
                ? tr('Appka nemá povolený fotoaparát. Číslo kódu sa dá aj napísať do hľadania.')
                : tr('Fotoaparát sa nedá spustiť. Číslo kódu sa dá napísať do hľadania.'),
            action: denied ? tr('Otvoriť nastavenia') : null,
            onAction: () => Tracking.fix('settings'),
          ),
        ],
      ),
    ),
  );
}

/// Kríž v strede a obrys kódu. Náhľad vypĺňa displej (BoxFit.cover), preto sa rovnako zväčší aj obrys.
class _AimPainter extends CustomPainter {
  _AimPainter(this.corners, this.image);

  final List<Offset> corners;
  final Size image;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final pen = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(middle - const Offset(24, 0), middle + const Offset(24, 0), pen);
    canvas.drawLine(middle - const Offset(0, 24), middle + const Offset(0, 24), pen);
    if (corners.length < 3 || image.isEmpty) return;
    final scale = max(size.width / image.width, size.height / image.height);
    final shift = middle - image.center(Offset.zero) * scale;
    canvas.drawPath(
      Path()..addPolygon([for (final c in corners) c * scale + shift], true),
      pen
        ..color = Palette.mint
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(_AimPainter old) => old.corners != corners || old.image != image;
}
