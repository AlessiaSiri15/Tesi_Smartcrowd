import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

class ApiService {
  static const String baseUrl = "https://10.0.2.2:5000/worker";

  // Client HTTP che ignora i certificati autofirmati locali (necessario per HTTPS su localhost in sviluppo)
  static http.Client _getClient() {
    HttpClient httpClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    return IOClient(httpClient);
  }
  // --- LOGIN MANAGER ---
  static Future<bool> login(String username, String password) async {
    final client = _getClient();
    try {
      final response = await client.post(
        Uri.parse('https://10.0.2.2:5000/api/register/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": username,
          "password": password,
        }),
      );

      print("📡 RISPOSTA LOGIN: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        return true; // Login riuscito, il client ha memorizzato il cookie di sessione
      }
      return false;
    } catch (e) {
      print("❌ ERRORE DI CONNESSIONE AL LOGIN: $e");
      return false;
    }
  }
  // --- RECUPERO CAMPAGNE MANAGER ---
  static Future<List<dynamic>> getCampaigns() async {
    final client = _getClient();
    try {
      final response = await client.get(
        Uri.parse('https://10.0.2.2:5000/api/crowdsourcer/getCampaigns'),
        headers: {"Content-Type": "application/json"},
      );

      print("📡 RISPOSTA GET CAMPAIGNS: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        // Il server restituisce un array JSON o un oggetto contenente la lista
        final data = jsonDecode(response.body);
        if (data is List) {
          return data;
        } else if (data is Map && data.containsKey('campaigns')) {
          return data['campaigns'];
        }
        return [];
      }
      return [];
    } catch (e) {
      print("❌ ERRORE NEL RECUPERO CAMPAGNE: $e");
      return [];
    }
  }

  static Future<void> submitMission({
    required String jobId, // <-- Questo deve essere il vero jobId di MongoDB
    required Map<String, List<Map<String, dynamic>>> collectedData,
    String? answer,
  }) async {
    final client = _getClient();
    List<Map<String, dynamic>> allRecords = [];
    collectedData.forEach((key, list) => allRecords.addAll(list));

    // 1. INVIO DATI DEI SENSORI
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
        final jsonString = await file.readAsString();
        final payloadData = jsonDecode(jsonString);

        final body = {
          "name": sensorName,
          "jobId": jobId, // ID di MongoDB del job
          "state": {
            "timestamp": timeString,
            "location": {
              "lat": lat,
              "lng": lng
            },
            "payload": payloadData
          }
        };

        try {
          final response = await client.post(
            Uri.parse('$baseUrl/sensorData/postReading'),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode(body),
          );

          print("📡 RISPOSTA SENSORE [JSON] $sensorName: ${response.statusCode} - ${response.body}");

          if (response.statusCode >= 400) {
            throw Exception("Errore dal server (${response.statusCode}) sul sensore $sensorName: ${response.body}");
          }
        } catch (e) {
          print("❌ ERRORE CRITICO SUL SENSORE [JSON] $sensorName: $e");
          rethrow;
        }

      } else {
        // Invio file multimediali (Multipart)
        var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/sensorData/postReading'));

        request.fields['name'] = sensorName;
        request.fields['jobId'] = jobId;
        request.fields['timestamp'] = timeString;
        request.fields['location'] = jsonEncode({
          "lat": lat,
          "lng": lng
        });

        request.files.add(await http.MultipartFile.fromPath('payload', file.path));

        // Eseguiamo la richiesta multipart con lo stream
        var streamedResponse = await client.send(request);
        var response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode >= 400) {
          throw Exception("Errore dal server (${response.statusCode}) sul file $sensorName: ${response.body}");
        }
      }
    }

    // 2. INVIO RISPOSTA TESTUALE (QUESTIONARIO)
    if (answer != null && answer.isNotEmpty) {
      final response = await client.post(
        Uri.parse('https://10.0.2.2:5000/worker/campaign/postJobAnswer'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "jobId": jobId,
          "jobAnswer": answer
        }),
      );

      if (response.statusCode >= 400) {
        throw Exception("Errore nell'invio della risposta: ${response.body}");
      }
    }
  }
}