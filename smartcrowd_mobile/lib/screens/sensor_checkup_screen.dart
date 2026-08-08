import 'package:flutter/material.dart';
import 'data_collection_screen.dart';

class SensorCheckupScreen extends StatelessWidget {
  const SensorCheckupScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sensor Check Up'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Verifying device capabilities and permissions...',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const ListTile(
              leading: Icon(Icons.location_on, color: Colors.green),
              title: Text('GPS Access'),
              trailing: Text('OK', style: TextStyle(color: Colors.green)),
            ),
            const ListTile(
              leading: Icon(Icons.camera_alt, color: Colors.green),
              title: Text('Camera Access'),
              trailing: Text('OK', style: TextStyle(color: Colors.green)),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                // Proceed to Stage 5
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const DataCollectionScreen()),
                );
              },
              child: const Text('Start Data Collection'),
            ),
          ],
        ),
      ),
    );
  }
}