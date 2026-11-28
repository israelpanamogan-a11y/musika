import 'dart:async';

import 'package:musika/core/widgets/decorations.dart';

/// Runs before every widget test file.
///
/// The decorative waveform is an endless animation. Freeze it here so
/// `pumpAndSettle()` can finish; production still animates normally.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SoundWave.animationsEnabled = false;
  await testMain();
}