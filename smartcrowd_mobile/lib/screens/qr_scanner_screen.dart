import 'package:flutter/material.dart';
import 'sensor_checkup_screen.dart';

class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join Campaign'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code_scanner, size: 100, color: Colors.blueGrey),
            const SizedBox(height: 20),
            const Text(
              'Scan the QR code on your desktop\nto start the task.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                // Simulate successful scan and navigation to Stage 4
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const SensorCheckupScreen()),
                );
              },
              child: const Text('Simulate QR Scan'),
            ),
          ],
        ),
      ),
    );
  }
}