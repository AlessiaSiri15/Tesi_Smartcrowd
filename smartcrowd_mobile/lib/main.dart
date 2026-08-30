import 'dart:io';
import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';

// Classe per bypassare i controlli SSL in ambiente di sviluppo locale
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Applica l'override globale per permettere chiamate HTTPS verso localhost/mkcert
  HttpOverrides.global = MyHttpOverrides();
// --- 2. INIZIALIZZA HIVE E APRI LA SCATOLA LOCALE ---
  await Hive.initFlutter();
  await Hive.openBox('offline_sensor_cache');
  await Hive.openBox('user_prefs_box');
  runApp(const SmartCrowdApp());
}

class SmartCrowdApp extends StatelessWidget {
  const SmartCrowdApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrowd Worker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
          ),
        ),
      ),
      home: const WelcomeScreen(),
    );
  }
}