import 'dart:convert';
import 'dart:io';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:path_provider/path_provider.dart';

class ApiService {
  //static const String baseUrl = "https://10.0.2.2:5000";
  //static const String baseUrl = "https://192.168.178.26:5000";
  //static const String baseUrl = "https://HpAle15:5000";
// Box di Hive per le preferenze utente
  static Box get _prefsBox => Hive.box('user_prefs_box');
  static const String _baseUrlKey = 'custom_base_url';

  /// Restituisce la baseUrl dinamica:
  /// - Legge l'indirizzo personalizzato salvato tramite la box (funziona sia su emulatore che su telefono).
  /// - Se non è stato salvato nulla, usa '10.0.2.2' come default per l'emulatore.
  static String get baseUrl {
    return _prefsBox.get(_baseUrlKey, defaultValue: "https://10.0.2.2:5000");
  }

  /// Salva il nuovo indirizzo del server in modo persistente nel dispositivo
  static Future<void> setBaseUrl(String newUrl) async {
    await _prefsBox.put(_baseUrlKey, newUrl);
    print("🌐 BaseUrl aggiornata e salvata in locale: $newUrl");
  }

  // Variabile per salvare manualmente il cookie di sessione (connect.sid)
  static String? _sessionCookie;

  // Client HTTP che ignora i certificati autofirmati locali
  static http.Client _getClient() {
    HttpClient httpClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    return IOClient(httpClient);
  }

  // Helper per aggiungere automaticamente il cookie di sessione agli headers se presente
  static Map<String, String> _getHeaders() {
    final headers = {"Content-Type": "application/json"};
    if (_sessionCookie != null) {
      headers["Cookie"] = _sessionCookie!;
    }
    return headers;
  }

  // --- LOGIN MANAGER ---
  static Future<bool> login(String username, String password) async {
    final client = _getClient();
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/api/register/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": username,
          "password": password,
        }),
      );

      print("📡 RISPOSTA LOGIN: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        // Estraiamo il cookie 'connect.sid' dagli headers della risposta del server
        final rawCookie = response.headers['set-cookie'];
        if (rawCookie != null) {
          _sessionCookie = rawCookie.split(';').first;
          print("🍪 Cookie di sessione salvato: $_sessionCookie");
        }
        return true;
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
        Uri.parse('$baseUrl/api/crowdsourcer/getCampaigns'),
        headers: _getHeaders(),
      );

      print("📡 RISPOSTA GET CAMPAIGNS: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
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
  // --- MODIFICA CAMPAGNA (MANAGER) ---
    static Future<bool> editCampaign({
      required String campaignId,
      required String title,
      required String description,
    }) async {
      final client = _getClient();
      try {
        final response = await client.post(
          Uri.parse('$baseUrl/api/crowdsourcer/editCampaign'),
          headers: _getHeaders(),
          body: jsonEncode({
            "id": campaignId,
            "title": title,
            "description": description,
          }),
        );

        print("📡 RISPOSTA EDIT CAMPAIGN: ${response.statusCode} - ${response.body}");

        if (response.statusCode == 200) {
          return true;
        }
        return false;
      } catch (e) {
        print("❌ ERRORE NELLA MODIFICA CAMPAGNA: $e");
        return false;
      }
    }


  // --- CREAZIONE CAMPAGNA (MANAGER) ---
  static Future<bool> createCampaign({
    required String title,
    required String description,
    required String campaignType,
    required String begin,
    required String end,
    required int buffer,
    required int totalJobs,
    required List<Map<String, dynamic>> sensors,
    required String timeToComplete,
    String? question,
    List<dynamic>? geojsonCoordinates,
  }) async {
    final client = _getClient();
    try {
      final bodyData = {
        "title": title,
        "description": description,
        "campaignType": campaignType,
        "begin": begin,
        "end": end,
        "buffer": buffer,
        "totalJobs": totalJobs,
        "sensors": sensors,
        "timeToComplete": timeToComplete,
        if (question != null && question.isNotEmpty) "question": question,
        "geojson": {
          "type": "MultiPoint",
          "coordinates": geojsonCoordinates ?? [],
        }
      };

      print("📡 INVIO NUOVA CAMPAGNA: $bodyData");

      final response = await client.post(
        Uri.parse('$baseUrl/api/crowdsourcer/createCampaign'),
        headers: _getHeaders(),
        body: jsonEncode(bodyData),
      );

      print("📡 RISPOSTA CREATE CAMPAIGN: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      return false;
    } catch (e) {
      print("❌ ERRORE NELLA CREAZIONE CAMPAGNA: $e");
      return false;
    }
  }

  // --- RECUPERO JOBS DI UNA CAMPAGNA (MANAGER) ---
  static Future<Map<String, dynamic>> getJobs(String campaignId) async {
    final client = _getClient();
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/crowdsourcer/getJobs?campaignId=$campaignId'),
        headers: _getHeaders(),
      );

      print("📡 RISPOSTA GET JOBS: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data is Map<String, dynamic> ? data : {};
      }
      return {};
    } catch (e) {
      print("❌ ERRORE NEL RECUPERO JOBS: $e");
      return {};
    }
  }
  // --- RECUPERO DATI SENSORI DI UN JOB (MANAGER) ---
  static Future<List<dynamic>> getSensorData(String jobId) async {
    final client = _getClient();
    try {
      final response = await client.get(
        Uri.parse('$baseUrl/api/crowdsourcer/getSensorData?jobId=$jobId'),
        headers: _getHeaders(),
      );

      print("📡 RISPOSTA GET SENSOR DATA: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data;
        }
      }
      return [];
    } catch (e) {
      print("❌ ERRORE NEL RECUPERO SENSOR DATA: $e");
      return [];
    }
  }


  // --- VALUTAZIONE JOB (MANAGER) ---
  static Future<bool> rateJob({
    required String jobId,
    required bool promote, // true se approvato, false se rifiutato/fallito
    String? comment,
  }) async {
    final client = _getClient();
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/api/crowdsourcer/rateJob'),
        headers: _getHeaders(),
        body: jsonEncode({
          "jobId": jobId,
          "promote": promote,
          if (comment != null) "comment": comment,
        }),
      );

      print("📡 RISPOSTA RATE JOB: ${response.statusCode} - ${response.body}");
      return response.statusCode == 200;
    } catch (e) {
      print("❌ ERRORE NELLA VALUTAZIONE DEL JOB: $e");
      return false;
    }
  }
// --- DOWNLOAD / RECUPERO MEDIA FILE (FOTO, AUDIO, VIDEO) ---
  static Future downloadMediaFile({
    required String sensorName,
    required String payloadId,
  }) async {
    final client = _getClient();
    final String lowerName = sensorName.toLowerCase();

    String endpoint = "worker/sensorData/getPhoto";
    String extension = "jpg";

    if (lowerName.contains('video')) {
      endpoint = "api/crowdsourcer/getVideo";
      extension = "mp4";
    } else if (lowerName.contains('audio')) {
      endpoint = "worker/sensorData/getAudio";
      extension = "mp3";
    } else {
      endpoint = "worker/sensorData/getPhoto";
    }

    final String url = '$baseUrl/$endpoint?id=$payloadId';

    try {
      print("📡 RICHIESTA DOWNLOAD FILE: $url");

      final request = http.Request('GET', Uri.parse(url));
      request.headers.addAll(_getHeaders());

      if (lowerName.contains('video') || lowerName.contains('audio')) {
        request.headers['Range'] = 'bytes=0-999999999';
      }

      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 206) {
        final directory = await getTemporaryDirectory();
        final filePath = '${directory.path}/media_${payloadId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
        final file = File(filePath);

        final sink = file.openWrite();
        await streamedResponse.stream.pipe(sink);
        await sink.close();

        print("✅ File scaricato con successo in locale: $filePath");
        return file;
      } else {
        print("❌ Errore server download media: ${streamedResponse.statusCode}");
      }
    } catch (e) {
      print("❌ ERRORE NEL DOWNLOAD DEL MEDIA: $e");
    }
    return null;
  }

  // --- SUBMIT MISSION (WORKER) ---
  static Future<void> submitMission({
    required String jobId,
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

        try {
          final response = await client.post(
            Uri.parse('$baseUrl/worker/sensorData/postReading'),
            headers: _getHeaders(),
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
        var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/worker/sensorData/postReading'));

        request.fields['name'] = sensorName;
        request.fields['jobId'] = jobId;
        request.fields['timestamp'] = timeString;
        request.fields['location'] = jsonEncode({
          "lat": lat,
          "lng": lng
        });

        // Aggiungiamo eventuali headers di cookie se necessario anche al multipart
        if (_sessionCookie != null) {
          request.headers['Cookie'] = _sessionCookie!;
        }

        request.files.add(await http.MultipartFile.fromPath('payload', file.path));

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
        Uri.parse('$baseUrl/worker/campaign/postJobAnswer'),
        headers: _getHeaders(),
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

// Rende pubblico il client per i media
  static http.Client getClientForMedia() {
    return _getClient();
  }

  // Rende pubblici gli headers con il cookie di sessione
  static Map<String, String> getAuthHeaders() {
    return _getHeaders();
  }
}