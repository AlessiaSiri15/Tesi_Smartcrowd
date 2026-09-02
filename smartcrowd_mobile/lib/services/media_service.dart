import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'api_service.dart';

/// [MediaService]
/// Servizio dedicato alla gestione, costruzione degli endpoint e download
/// dei file multimediali (video, audio, foto) dal server remoto,
/// gestendo opportunamente l'autenticazione, gli header di streaming (Range) e la cache temporanea.
class MediaService {

  /// Costruisce l'URL completo del server in base alla tipologia di sensore
  /// e all'identificativo univoco del payload ([payloadId]).
  static String getMediaUrl({required String sensorName, required String payloadId}) {
    final String lowerName = sensorName.toLowerCase();

    if (lowerName.contains('video')) {
      return "${ApiService.baseUrl}/api/crowdsourcer/getVideo?id=$payloadId";
    } else if (lowerName.contains('audio')) {
      // Usiamo lo stesso prefisso /api/crowdsourcer/ che abbiamo testato con successo!
      return "${ApiService.baseUrl}/api/crowdsourcer/getAudio?id=$payloadId";
    } else {
      return "${ApiService.baseUrl}/worker/sensorData/getPhoto?id=$payloadId";
    }
  }

  /// Recupera gli header di autenticazione necessari per le richieste HTTP protette.
  static Map<String, String> getAuthHeaders() {
    return ApiService.getAuthHeaders();
  }

  /// Scarica il file multimediale sul dispositivo mobile (gestendo correttamente Range e streaming)
  /// salvandolo temporaneamente nella memoria del dispositivo.
  static Future downloadAndSaveMedia({
    required String sensorName,
    required String payloadId,
  }) async {
    try {
      final String url = getMediaUrl(sensorName: sensorName, payloadId: payloadId);
      final client = ApiService.getClientForMedia();
      final String lowerName = sensorName.toLowerCase();

      final request = http.Request('GET', Uri.parse(url));
      request.headers.addAll(ApiService.getAuthHeaders());

      if (lowerName.contains('video') || lowerName.contains('audio')) {
        request.headers['Range'] = 'bytes=0-999999999';
      }

      // Invio della richiesta HTTP in modalità streaming tramite il client HTTP configurato
      final streamedResponse = await client.send(request);

      // Gestione dei codici di risposta HTTP 200 (OK) o 206 (Partial Content - comune nei flussi video/audio)
      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 206) {
        final directory = await getTemporaryDirectory();

        // Determinazione dell'estensione del file in base al tipo di sensore
        String extension = "jpg";
        if (lowerName.contains('audio')) {
          //extension = "mp3";
          extension = "wav";
        } else if (lowerName.contains('video')) {
          extension = "mp4";
        }

        // Definizione del percorso temporaneo locale per il salvataggio del file
        final filePath = '${directory.path}/media_${payloadId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
        final file = File(filePath);

        // Scrittura dei dati a blocchi (stream) direttamente su file per ottimizzare la memoria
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
}