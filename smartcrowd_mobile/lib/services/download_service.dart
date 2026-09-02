import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart';

/// [DownloadService]
/// Servizio di utilità responsabile della trasformazione dei dati dei sensori
/// in formato tabulare (CSV) e della gestione dell'esportazione/condivisione dei file generati.
class DownloadService {

  /// Converte i dati del sensore in formato CSV e avvia il salvataggio/condivisione del file
  static Future<void> downloadSensorCsv({
    required String sensorName,
    required List<dynamic> readings,
  }) async {
    // Interrompe l'esecuzione se non sono presenti letture da esportare
    if (readings.isEmpty) return;

    try {
      // 1. Costruiamo l'intestazione e le righe del file CSV
      StringBuffer csvContent = StringBuffer();
      // Scrittura dell'intestazione di colonna standard
      csvContent.writeln("Timestamp,Latitude,Longitude,PayloadData");

      for (var r in readings) {
        final timestamp = r['timestamp'] ?? '';
        final location = r['location'] ?? '' ;
        final lat = location['lat'] ?? '';
        final lng = location['lng'] ?? '';

        // Appiattiamo il payload in formato JSON string o stringa pulita
        final payload = r['payload'];
        String payloadStr = '';
        if (payload is Map) {
          payloadStr = payload.entries.map((e) => "${e.key}:${e.value}").join(";");
        } else {
          payloadStr = payload.toString().replaceAll(',', ' ');
        }

        // Formattazione della singola riga CSV con i dati estratti
        csvContent.writeln("$timestamp,$lat,$lng,\"$payloadStr\"");
      }

      // 2. Troviamo una cartella temporanea o dei documenti del dispositivo
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/${sensorName}_data.csv';

      // Scrittura fisica del file CSV nella directory temporanea del dispositivo
      final File file = File(path);
      await file.writeAsString(csvContent.toString());

      print("📂 File CSV generato con successo in: $path");

      // 3. Sfruttiamo share_plus per permettere all'utente di salvarlo su Drive, inviarselo via email o scaricarlo
      await Share.shareXFiles(
        [XFile(path)],
        text: 'Dati esportati per il sensore: $sensorName',
      );

    } catch (e) {
      print("❌ Errore durante la generazione del CSV: $e");
    }
  }
}