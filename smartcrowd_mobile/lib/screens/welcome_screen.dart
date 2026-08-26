import 'package:flutter/material.dart';
import 'worker/qr_scanner_screen.dart';
import 'worker/mission_details_screen.dart';
import 'manager/login_screen.dart';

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

                    // 3. Andiamo subito alla schermata della missione senza blocchi di rete
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Missione caricata con successo!')),
                      );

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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Gestisci le campagne? ', style: TextStyle(fontSize: 15, color: Colors.grey)),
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