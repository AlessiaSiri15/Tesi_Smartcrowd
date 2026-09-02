import 'package:flutter/material.dart';
import 'worker/qr_scanner_screen.dart';
import 'worker/mission_details_screen.dart';
import 'manager/login_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/server_config_helper.dart';

/// [WelcomeScreen]
/// Schermata iniziale (Landing Page) dell'applicazione lato Worker.
/// Fornisce l'accesso rapido alla scansione del QR code per avviare una missione
/// e un'opzione di reindirizzamento al pannello di login per i gestori (Crowdsourcer).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          // --- ICONA PER APRIRE IL TASK DI MICROWORKERS ---
          // Pulsante nella barra superiore per l'apertura esterna del portale Microworkers tramite URL launcher
          IconButton(
            icon: const Icon(Icons.format_list_bulleted, color: Colors.black87, size: 28),
            tooltip: 'Microworkers Tasks',
            onPressed: () async {
              final Uri url = Uri.parse('https://www.microworkers.com/worker_start.php');
              try {
                // Proviamo ad aprirlo direttamente forzando l'applicazione esterna (browser)
                bool launched = await launchUrl(
                  url,
                  mode: LaunchMode.externalApplication,
                );

                if (!launched) {
                  print("❌ Impossibile lanciare l'URL direttamente");
                }
              } catch (e) {
                print("❌ Errore eccezione apertura link: $e");
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),

              // --- GESTURE DETECTOR PER LA CONFIGURAZIONE IP ---
              // Tenendo premuto il dito sulla scritta "Welcome", si aprirà il popup per inserire l'IP
              GestureDetector(
                onLongPress: () {
                  ServerConfigHelper.showConfigDialog(context);
                },
                child: const Text(
                  'Welcome',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),

              const Spacer(),
              // Pulsante principale per avviare la scansione del QR code della missione
              ElevatedButton.icon(
                onPressed: () async {
                  // 1. Apriamo la fotocamera per scansionare il QR code reale
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const QrScannerScreen()),
                  );
                  print("QR GREZZO LETTO: $result");

                  // 2. Se l'utente ha scansionato con successo un QR code valido
                  if (result != null && result is String && context.mounted) {

                    // Estrariamo i parametri dai segmenti dell'URL del QR code:
                    // Es: https://localhost:3000/sensorCollect/campaignId/slotId/workerId/jobId
                    Uri uri = Uri.parse(result);
                    List<String> segments = uri.pathSegments;

                    // Validazione strutturale dei segmenti dell'URL estratto
                    if (segments.length < 5) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Invalid or incomplete QR code!')),
                      );
                      return;
                    }

                    final campaignId = segments[1];
                    final slotId = segments[2];
                    final workerId = segments[3];
                    final jobId = segments[4];

                    print("Estratti -> Campagna: $campaignId, Slot: $slotId, Worker: $workerId, Job: $jobId");

                    // 3. Andiamo subito alla schermata della missione senza blocchi di rete
                    if (context.mounted) {
                     // ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mission successfully loaded!')),);

                      // Navigazione verso i dettagli della missione passando gli identificativi estratti
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MissionDetailsScreen(
                            campaignId: campaignId,
                            workerId: workerId,
                            slotId: slotId,
                            jobId: jobId,
                          ),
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
              // Sezione inferiore per il passaggio alla schermata di login riservata ai manager
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Are you a crowdsourcer? ', style: TextStyle(fontSize: 15, color: Colors.grey)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                      );
                    },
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