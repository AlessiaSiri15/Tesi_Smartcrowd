import 'package:flutter/material.dart';
import 'screens/qr_scanner_screen.dart';

void main() {
  runApp(const SmartCrowdWorkerApp());
}

class SmartCrowdWorkerApp extends StatelessWidget {
  const SmartCrowdWorkerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrowd Worker',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const QrScannerScreen(),
    );
  }
}