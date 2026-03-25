import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'screens/disclaimer_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SkinSenseApp());
}

class SkinSenseApp extends StatelessWidget {
  const SkinSenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkinSense',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const DisclaimerScreen(),
    );
  }
}
