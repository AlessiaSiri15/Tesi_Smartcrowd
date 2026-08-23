import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  // IP corretto per l'emulatore Android che punta al PC locale sulla porta 5000
  static const String baseUrl = "https://10.0.2.2:5000/worker";

  /// Metodo statico per inviare i dati raccolti al server tramite mappe JSON
  static Future<void> submitMission({
    required String jobId,
    required Map<String, List<Map<String, dynamic>>> collectedData,
    String? answer,
  }) async {
    List<Map<String, dynamic>> allRecords = [];
    collectedData.forEach((key, list) => allRecords.addAll(list));

    // 1. CICLO SU TUTTI I DATI RACCOLTI (JSON e File)
    for (var record in allRecords) {
      final String filePath = record['payload'] ?? '';
      final file = File(filePath);
      if (!(await file.exists())) continue;

      final isJson = file.path.toLowerCase().endsWith('.json');
      String timeString;

      try {
        timeString = DateTime.parse(record['timestamp']).toIso8601String();
      } catch (_) {
        final timestampInt = int.parse(record['timestamp'].toString());
        timeString = DateTime.fromMillisecondsSinceEpoch(timestampInt).toIso8601String();
      }

      final String sensorName = record['sensorName'] ?? 'unknown';
      final double lat = record['lat'] ?? 0.0;
      final double lng = record['lng'] ?? 0.0;

      if (isJson) {
        // ==========================================
        // A. INVIO SENSORI MATEMATICI (JSON PURO)
        // ==========================================
        final jsonString = await file.readAsString();
        final payloadData = jsonDecode(jsonString);

        final body = {
          "name": sensorName,
          "jobId": jobId,
          "state": {
            "timestamp": timeString,
            "location": {
              "lat": lat,
              "lng": lng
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
          throw Exception("Errore dal server sul sensore $sensorName");
        }

      } else {
        // ==========================================
        // B. INVIO MEDIA (FOTO, AUDIO, VIDEO) -> MULTIPART
        // ==========================================
        var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/sensorData/postReading'));

        request.fields['name'] = sensorName;
        request.fields['jobId'] = jobId;
        request.fields['timestamp'] = timeString;
        request.fields['location'] = jsonEncode({
          "lat": lat,
          "lng": lng
        });

        request.files.add(await http.MultipartFile.fromPath('payload', file.path));

        var streamedResponse = await request.send();
        if (streamedResponse.statusCode >= 400) {
          throw Exception("Errore dal server sul file $sensorName");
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