import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../database/entities/data_record.dart'; // Assicurati che il percorso sia corretto

class ApiService {
  // ⚠️ ATTENZIONE: Sostituisci questo IP con quello del server del tuo prof!
  static const String baseUrl = "http://192.168.1.50:5000/worker";

  /// Metodo statico per inviare i dati raccolti al server
  static Future<void> submitMission({
    required String jobId,
    required Map<String, List<DataRecord>> collectedData,
    String? answer,
  }) async {
    List<DataRecord> allRecords = [];
    collectedData.forEach((key, list) => allRecords.addAll(list));

    // 1. CICLO SU TUTTI I DATI RACCOLTI (JSON e File)
    for (var record in allRecords) {
      final file = File(record.payload);
      if (!(await file.exists())) continue;

      final isJson = file.path.toLowerCase().endsWith('.json');
      String timeString;
      try {
        // Prova a leggerla direttamente come data (es. "2026-08-18T...")
        timeString = DateTime.parse(record.timestamp).toIso8601String();
      } catch (_) {
        // Se fallisce, significa che era un numero di millisecondi salvato come testo
        final timestampInt = int.parse(record.timestamp);
        timeString = DateTime.fromMillisecondsSinceEpoch(timestampInt).toIso8601String();
      }

      if (isJson) {
        // ==========================================
        // A. INVIO SENSORI MATEMATICI (JSON PURO)
        // ==========================================
        final jsonString = await file.readAsString();
        final payloadData = jsonDecode(jsonString);

        final body = {
          "name": record.sensorName,
          "jobId": jobId,
          "state": {
            "timestamp": timeString,
            "location": {
              "lat": record.lat ?? 0.0,
              "lng": record.lng ?? 0.0
            },
            "payload": payloadData
          }
        };

        final response = await http.post(
          Uri.parse('$baseUrl/sensorData/postReading'),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(body),
        );

        if (response.statusCode >= 400) {
          throw Exception("Errore dal server sul sensore ${record.sensorName}");
        }

      } else {
        // ==========================================
        // B. INVIO MEDIA (FOTO, AUDIO, VIDEO) -> MULTIPART
        // ==========================================
        var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/sensorData/postReading'));

        request.fields['name'] = record.sensorName;
        request.fields['jobId'] = jobId;
        request.fields['timestamp'] = timeString;
        request.fields['location'] = jsonEncode({
          "lat": record.lat ?? 0.0,
          "lng": record.lng ?? 0.0
        });

        // Alleghiamo il file fisico rinominandolo 'payload'
        request.files.add(await http.MultipartFile.fromPath('payload', file.path));

        var streamedResponse = await request.send();
        if (streamedResponse.statusCode >= 400) {
          throw Exception("Errore dal server sul file ${record.sensorName}");
        }
      }
    }

    // ==========================================
    // 2. INVIO RISPOSTA TESTUALE (QUESTIONARIO)
    // ==========================================
    if (answer != null && answer.isNotEmpty) {
      final response = await http.post(
        Uri.parse('$baseUrl/campaign/postJobAnswer'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "jobId": jobId,
          "jobAnswer": answer
        }),
      );

      if (response.statusCode >= 400) {
        throw Exception("Errore nell'invio della risposta");
      }
    }
  }
}