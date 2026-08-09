import 'package:flutter/material.dart';
import 'qr_scanner_screen.dart';
import '../database/app_database.dart';
import '../database/mock_data_seeder.dart';
import 'mission_details_screen.dart';

class WelcomeScreen extends StatelessWidget {
  // Aggiungiamo il database come parametro per poterlo usare
  final AppDatabase database;

  const WelcomeScreen({Key? key, required this.database}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              const Text(
                'Welcome',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () async {
                  // 1. Apriamo la fotocamera
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const QrScannerScreen()),
                  );

                  // 2. Se l'utente ha scansionato qualcosa
                  if (result != null && result is String && context.mounted) {

                    // --- LOGICA DI ESTRAZIONE ---
                    // Se il QR è "https://smartcrowd.app/assign/65c3..."
                    // result.split('/') divide la stringa a ogni barra.
                    // .last prende l'ultimo pezzo, ovvero l'ID!
                    final jobId = result.split('/').last;
                    print("ID estratto dal QR: $jobId");

                    // 3. Mostriamo un popup di "Caricamento" per simulare Internet
                    showDialog(
                      context: context,
                      barrierDismissible: false, // L'utente non può chiuderlo cliccando fuori
                      builder: (BuildContext context) {
                        return const AlertDialog(
                          content: Row(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(width: 20),
                              Expanded(child: Text("Download missione in corso...")),
                            ],
                          ),
                        );
                      },
                    );

                    // 4. Simuliamo un ritardo di rete di 2 secondi
                    await Future.delayed(const Duration(seconds: 2));

                    // 5. "Scarichiamo" i dati salvandoli nel database locale
                    // Nel mondo reale, qui farai la HTTP GET e salverai i risultati
                    await MockDataSeeder.seedDatabase(database);

                    // 6. Chiudiamo il popup di caricamento
                    if (context.mounted) Navigator.pop(context);

                    // 7. Andiamo alla prossima schermata!
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Missione pronta!')),
                      );

                      // Rimpiazza la WelcomeScreen con la schermata dei dettagli
                      // (usiamo pushReplacement così se preme "indietro" non torna allo scanner)
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MissionDetailsScreen(database: database),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.qr_code_scanner, size: 32),
                label: const Text(
                  'Scan QrCode',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Gestisci le campagne? ', style: TextStyle(fontSize: 15, color: Colors.grey)),
                  GestureDetector(
                    onTap: () => print("Login cliccato"),
                    child: const Text(
                      'Login',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blue, decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}