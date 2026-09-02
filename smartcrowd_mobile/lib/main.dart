import 'dart:io';
import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// [MyHttpOverrides]
/// Classe di servizio personalizzata per estendere [HttpOverrides].
/// Necessaria in fase di sviluppo/debugging per consentire all'applicazione mobile
/// di comunicare via HTTPS con il server locale, bypassando i controlli
/// sui certificati SSL autofirmati (self-signed certificates).
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

/// Punto di ingresso principale dell'applicazione Flutter.
/// Gestisce l'inizializzazione dei binding di Flutter, l'applicazione delle politiche HTTP
/// e l'avvio del database locale persistente (Hive).
void main() async {
  // Garantisce che i bindings di Flutter siano completamente inizializzati
  // prima di eseguire operazioni asincrone o interfacciarsi con i plugin nativi.
  WidgetsFlutterBinding.ensureInitialized();

  // Applica l'override globale per permettere chiamate HTTPS verso localhost/server di sviluppo
  HttpOverrides.global = MyHttpOverrides();

  // --- INIZIALIZZAZIONE DEL SISTEMA DI PERSISTENZA LOCALE (HIVE) ---
  // Inizializza Hive per l'utilizzo all'interno dell'ambiente Flutter.
  await Hive.initFlutter();

  // Apre i box di archiviazione locale dedicati rispettivamente
  // alla cache offline dei sensori e alle preferenze utente.
  await Hive.openBox('offline_sensor_cache');
  await Hive.openBox('user_prefs_box');

  // Avvio dell'applicazione radice
  runApp(const SmartCrowdApp());
}

/// [SmartCrowdApp]
/// Widget principale (Root) dell'applicazione lato Worker.
/// Configura il MaterialApp, il tema globale e la schermata iniziale di benvenuto.
class SmartCrowdApp extends StatelessWidget {
  const SmartCrowdApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrowd Worker',
      // Disabilita il banner di debug nell'angolo superiore destro dell'interfaccia
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Configurazione globale dello stile per i bottoni primari (ElevatedButton)
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
          ),
        ),
      ),
      // Imposta la schermata di benvenuto/autenticazione come punto di partenza
      home: const WelcomeScreen(),
    );
  }
}