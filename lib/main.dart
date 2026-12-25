import 'package:flutter/material.dart';
import 'reminder.dart';
import 'suite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await restorePalette();
  await reminders.start();
  runApp(const ToolboxApp());
}
