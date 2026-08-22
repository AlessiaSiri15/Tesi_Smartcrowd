import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/io_client.dart';
import 'qr_scanner_screen.dart';
import 'mission_details_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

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
                  // 1. Apriamo la fotocamera per scansionare il QR code reale
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const QrScannerScreen()),
                  );
                  print("QR GREZZO LETTO: $result");

                  // 2. Se l'utente ha scansionato il QR code
                  if (result != null && result is String && context.mounted) {

                    // Estrariamo i parametri dai segmenti dell'URL del QR code:
                    // Es: https://localhost:3000/sensorCollect/campaignId/slotId/workerId/jobId
                    Uri uri = Uri.parse(result);
                    List<String> segments = uri.pathSegments;

                    if (segments.length < 5) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('QR Code non valido o incompleto!')),
                      );
                      return;
                    }

                    final campaignId = segments[1];
                    final slotId = segments[2];
                    final workerId = segments[3];
                    final jobId = segments[4];

                    print("Estratti -> Campagna: $campaignId, Slot: $slotId, Worker: $workerId, Job: $jobId");

                    // 3. Mostriamo il caricamento
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (BuildContext context) {
                        return const AlertDialog(
                          content: Row(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(width: 20),
                              Expanded(child: Text("Verifica missione sul server...")),
                            ],
                          ),
                        );
                      },
                    );
                    // 1. Creiamo un client HTTP personalizzato che ignora i certificati locali
                    HttpClient httpClient = HttpClient()
                      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
                    IOClient ioClient = IOClient(httpClient);
                    try {
                      final url = Uri.parse('https://10.0.2.2:5000/worker/campaign/checkExistanceAndCreate');

                      final response = await http.post(
                        url,
                        headers: {"Content-Type": "application/json"},
                        body: jsonEncode({
                          "slotId": slotId,
                          "workerId": workerId,
                          "campaignIDMW": campaignId,
                          "campaignId": null,
                        }),
                      );

                      // 5. Chiudiamo il dialog di caricamento
                      if (context.mounted) Navigator.pop(context);

                      if (response.statusCode == 200 || response.statusCode == 201) {
                        // Il server ci ha restituito il jobId nel JSON (es. {"message": "..."} oppure come stringa pura)
                        String jobId = "";
                        try {
                          final responseBody = jsonDecode(response.body);
                          if (responseBody is Map && responseBody.containsKey('message')) {
                            jobId = responseBody['message'];
                          } else {
                            jobId = response.body;
                          }
                        } catch (_) {
                          jobId = response.body.replaceAll('"', '');
                        }

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Missione caricata con successo!')),
                          );

                          // Passiamo tutti i dati necessari alla schermata dei dettagli missione
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MissionDetailsScreen(
                                campaignId: campaignId,
                                workerId: workerId,
                                slotId: slotId,
                              ),
                            ),
                          );
                        }
                      } else {
                        // Errore restituito dal server (es. job non attivo o parametri errati)
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Errore dal server: ${response.body}')),
                          );
                        }
                      }
                    } catch (e) {
                      // Errore di rete (es. server spento o problemi di connessione)
                      if (context.mounted) Navigator.pop(context);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Errore di connessione: $e')),
                        );
                      }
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