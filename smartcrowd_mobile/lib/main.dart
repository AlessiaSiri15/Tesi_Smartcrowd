import 'package:flutter/material.dart';

// Importa il database e il seeder
import 'database/app_database.dart';
import 'database/mock_data_seeder.dart';

// Importa la schermata che abbiamo appena creato
import 'screens/welcome_screen.dart';

void main() async {
  // 1. Obbligatorio per far comunicare Flutter con SQLite prima di avviare l'app
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Inizializza il database locale tramite Floor
  final database = await $FloorAppDatabase.databaseBuilder('smartcrowd_worker.db').build();

  // 3. Esegue il seeder (se la campagna esiste già, salterà l'inserimento)
  //await MockDataSeeder.seedDatabase(database);

  // 4. Avvia l'interfaccia grafica passandole il database pronto all'uso
  runApp(SmartCrowdApp(database: database));
}

class SmartCrowdApp extends StatelessWidget {
  final AppDatabase database;

  const SmartCrowdApp({Key? key, required this.database}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrowd Worker',
      debugShowCheckedModeBanner: false, // Rimuove la striscia "DEBUG" in alto a destra
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Imposta uno stile di default per i bottoni in tutta l'app
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent, // Colore del tasto
            foregroundColor: Colors.white, // Colore del testo/icona
          ),
        ),
      ),
      // Mostra la WelcomeScreen all'avvio
      home: WelcomeScreen(database: database),
    );
  }
}