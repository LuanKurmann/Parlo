import 'dart:async';

import 'package:parlo/widgets/pfiff.dart';

/// Läuft automatisch vor allen Tests in diesem Ordner (Flutter-Konvention).
///
/// Pfiff bewegt sich endlos. `pumpAndSettle` wartet, bis keine Animation
/// mehr läuft, und würde deshalb nie fertig. In Tests steht Pfiff still;
/// test/widgets/pfiff_test.dart schaltet die Animation gezielt wieder ein.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Pfiff.animationsEnabled = false;
  await testMain();
}
