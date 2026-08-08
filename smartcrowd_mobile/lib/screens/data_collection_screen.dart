import 'package:flutter/material.dart';
import 'job_status_screen.dart';

class DataCollectionScreen extends StatelessWidget {
  const DataCollectionScreen({Key? key}) : super(key: key);

  void _showCollectionPopup(BuildContext context, String dataType) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Capture $dataType'),
          content: Text('Please capture the required $dataType for this campaign.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                // Simulate capture and close popup
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$dataType captured successfully!')),
                );
              },
              child: const Text('Confirm Capture'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Job'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cancel),
            onPressed: () {
              // Handle Stage 5 exit/cancel
            },
            tooltip: 'Cancel Job',
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Campaign Instructions:\nTake a photo of a vehicle.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.camera),
              label: const Text('Capture Photo'),
              onPressed: () => _showCollectionPopup(context, 'Photo'),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () {
                // Submit job and go to Stage 7
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const JobStatusScreen()),
                );
              },
              child: const Text('Submit Work'),
            ),
          ],
        ),
      ),
    );
  }
}