import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'api_service.dart';

class MediaService {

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

  static Map<String, String> getAuthHeaders() {
    return ApiService.getAuthHeaders();
  }

  /// Scarica il file multimediale sul dispositivo mobile (gestendo correttamente Range e streaming)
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

      // NOTA CHIAVE: Sia video che audio richiedono l'header Range sul server del professore!
      if (lowerName.contains('video') || lowerName.contains('audio')) {
        request.headers['Range'] = 'bytes=0-999999999';
      }

      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 206) {
        final directory = await getTemporaryDirectory();

        String extension = "jpg";
        if (lowerName.contains('audio')) {
          extension = "mp3";
        } else if (lowerName.contains('video')) {
          extension = "mp4";
        }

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
}