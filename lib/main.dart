import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app/rose_app.dart';
import 'core/services/reminder_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await ReminderService.instance.initialize(); } catch (_) {}
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const RoseApp());
}
