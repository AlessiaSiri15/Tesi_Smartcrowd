import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'api_service.dart';

class MediaService {

  static String getMediaUrl({required String sensorName, required String payloadId}) {
    final String lowerName = sensorName.toLowerCase();

    if (lowerName.contains('video')) {
      // Rotta esatta usata dal web React del professore (/api/crowdsourcer/getVideo)
      return "${ApiService.baseUrl}/api/crowdsourcer/getVideo?id=$payloadId";
    } else if (lowerName.contains('audio')) {
      return "${ApiService.baseUrl}/worker/sensorData/getAudio?id=$payloadId";
    } else {
      return "${ApiService.baseUrl}/worker/sensorData/getPhoto?id=$payloadId";
    }
  }



  /// Restituisce gli headers di autenticazione con il cookie di sessione
  static Map<String, String> getAuthHeaders() {
    return ApiService.getAuthHeaders();
  }
  /// Scarica il file multimediale sul dispositivo mobile
  static Future downloadAndSaveMedia({
    required String sensorName,
    required String payloadId,
  }) async {
    try {
      final String url = getMediaUrl(sensorName: sensorName, payloadId: payloadId);
      final client = ApiService.getClientForMedia();

      final response = await client.get(
        Uri.parse(url),
        headers: ApiService.getAuthHeaders(),
      );

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final directory = await getTemporaryDirectory();

        String extension = "jpg";
        final String lowerName = sensorName.toLowerCase();
        if (lowerName.contains('audio')) {
          extension = "mp3";
        } else if (lowerName.contains('video')) {
          extension = "mp4";
        }

        final filePath = '${directory.path}/media_${payloadId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);
        return file;
      }
    } catch (e) {
      print("❌ Errore durante il download del file multimediale: $e");
    }
    return null;
  }
}