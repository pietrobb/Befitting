import 'package:flutter/material.dart';

import 'tracking_page.dart';

void main() => runApp(const BefittingApp());

class BefittingApp extends StatelessWidget {
  const BefittingApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Befitting',
    theme: ThemeData(colorSchemeSeed: Colors.blueGrey),
    darkTheme: ThemeData(colorSchemeSeed: Colors.blueGrey, brightness: Brightness.dark),
    home: const TrackingPage(),
  );
}
