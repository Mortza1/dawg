import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/app_provider.dart';
import 'providers/good_provider.dart';
import 'providers/gym_provider.dart';
import 'screens/splash_screen.dart';
import 'services/plan_reader.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);
  final prefs = await SharedPreferences.getInstance();
  final original = PlanReader().read(jsonDecode(await rootBundle.loadString('assets/plan.json')))!;
  final app = AppProvider(prefs, originalPlan: original);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        ChangeNotifierProvider(create: (_) => GoodProvider(prefs, app)),
        ChangeNotifierProvider(create: (_) => GymProvider(prefs, app, keys: SecureKeyStore())),
      ],
      child: const DawgApp(),
    ),
  );
}

class DawgApp extends StatelessWidget {
  const DawgApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DAWG',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
