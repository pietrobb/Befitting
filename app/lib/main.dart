import 'package:flutter/material.dart';

import 'design.dart';
import 'tracking_page.dart';

void main() => runApp(const BefittingApp());

class BefittingApp extends StatelessWidget {
  const BefittingApp({super.key});

  @override
  Widget build(BuildContext context) =>
      MaterialApp(title: 'Befitting', theme: befittingTheme(), home: const TrackingPage());
}
