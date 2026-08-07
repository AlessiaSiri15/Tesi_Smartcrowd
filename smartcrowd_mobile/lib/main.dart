import 'package:flutter/material.dart';

void main() {
  runApp(const SmartCrowdApp());
}

class SmartCrowdApp extends StatelessWidget {
  const SmartCrowdApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrowd',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Benvenuto Worker'),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Bottone per lo Scanner QR
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Inserire qui la logica di apertura fotocamera
                debugPrint("Apertura scanner QR code...");
              },
              icon: const Icon(Icons.qr_code_scanner),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
                child: Text(
                  'Scanner QrCode',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ),
            const SizedBox(height: 40), // Spazio tra il bottone e il link
            // Testo cliccabile per il Login
            TextButton(
              onPressed: () {
                // Navigazione verso la seconda pagina
                Navigator.push(
                );
              },
              child: const Text(
                'Vai al Login',
                style: TextStyle(
                  fontSize: 16,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

