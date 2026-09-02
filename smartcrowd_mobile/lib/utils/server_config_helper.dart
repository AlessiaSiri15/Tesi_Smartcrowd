import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ServerConfigHelper {
  /// Mostra un popup per visualizzare e modificare al volo l'indirizzo IP/URL del server
  static void showConfigDialog(BuildContext context) {
    final TextEditingController ipController = TextEditingController(
      text: ApiService.baseUrl,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Configura Server URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Inserisci l\'indirizzo IP del server (es. emulatore o hotspot del telefono):',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ipController,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                border: OutlineInputBorder(),
                hintText: 'https://192.168.x.x:5000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ANNULLA'),
          ),
          ElevatedButton(
            onPressed: () async {
              String newUrl = ipController.text.trim();
              if (newUrl.isNotEmpty) {
                // Salviamo l'URL in Hive
                await ApiService.setBaseUrl(newUrl);

                if (context.mounted) {
                  Navigator.pop(context);
    /*ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('URL aggiornato a: $newUrl'),
                      backgroundColor: Colors.green,
                    ),
                  );*/
                }
              }
            },
            child: const Text('SALVA'),
          ),
        ],
      ),
    );
  }
}