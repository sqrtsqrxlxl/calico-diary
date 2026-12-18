import 'dart:async';

import 'package:kronoblok/day_view.dart';

/// Runs before every test file. The day timeline normally opens on the
/// current hour; tests tap the first rows, so they keep it at midnight.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  scrollTimelineToNow = false;
  await testMain();
}
