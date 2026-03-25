import 'package:flutter/material.dart';
import 'package:project_prm/main.dart' as app_main;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const app_main.ProjectPrmLocalApp());
}

// Keep the class for backward compatibility if something references it.
class SmokeMainApp extends StatelessWidget {
  const SmokeMainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const app_main.ProjectPrmLocalApp();
  }
}
