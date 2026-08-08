import 'package:flutter/material.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Colore di sfondo pulito
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),

              // --- 1. Titolo in alto ---
              const Text(
                'Welcome',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),

              const Spacer(), // Spinge il bottone al centro

              // --- 2. Bottone centrale per il QR Code ---
              ElevatedButton.icon(
                onPressed: () {
                  // TODO: Qui in futuro collegheremo lo scanner
                  print("Apertura scanner QR...");
                },
                icon: const Icon(
                  Icons.qr_code_scanner,
                  size: 32,
                ),
                label: const Text(
                  'Scan QrCode',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  // Forma rettangolare con border radius morbido
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2, // Leggera ombra per dare tridimensionalità
                ),
              ),

              const Spacer(), // Spinge il testo in basso

              // --- 3. Testo in basso con il link (attualmente inattivo) ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Gestisci le campagne? ',
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // Al momento non fa nulla, come da tua richiesta
                      print("Click su Login: nessuna azione assegnata.");
                    },
                    child: const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                        decoration: TextDecoration.underline, // Lo fa sembrare un link
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10), // Piccolo margine finale
            ],
          ),
        ),
      ),
    );
  }
}