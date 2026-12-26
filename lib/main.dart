import 'package:flutter/material.dart';
import 'l10n/l10n.dart';
import 'reminder.dart';
import 'suite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await restorePalette();
  await restoreLanguage();
  await reminders.start();
  runApp(const ToolboxApp());
}
