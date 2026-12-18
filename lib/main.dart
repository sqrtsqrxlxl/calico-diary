import 'package:flutter/material.dart';
import 'suite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await restorePalette();
  runApp(const ToolboxApp());
}
