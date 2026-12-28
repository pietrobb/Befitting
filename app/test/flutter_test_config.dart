import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Texty v testoch sú slovenské, testovací telefón je inak anglický.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localesTestValue = const [Locale('sk')];
  await testMain();
}
