import 'dart:io';

import 'package:gymtara/core/nfc/test_tag.dart';
import 'package:gymtara/features/checkin/providers/spike_controller.dart';

Future<void> main() async {
  final result = await submitSpike(testMessage, Stopwatch()..start());
  if (!result.startsWith('Local test saved')) throw StateError(result);
  stdout.writeln(result);
}
