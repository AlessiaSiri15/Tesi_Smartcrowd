import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'api_service.dart';

class MediaService {
  /// Restituisce l'URL corretto per visualizzare o scaricare il file multimediale dal server
  static String getMediaUrl({required String sensorName, required String payloadId}) {
    final String lowerName = sensorName.toLowerCase();

    if (lowerName.contains('video')) {
      return "${ApiService.baseUrl}/crowdsourcer/getVideo?id=$payloadId";
    } else if (lowerName.contains('audio')) {
      return "${ApiService.baseUrl}/sensorData/getAudio?id=$payloadId";
    } else {
      return "${ApiService.baseUrl}/sensorData/getPhoto?id=$payloadId";
    }
  }

  /// Scarica il file multimediale (mp4, mp3, foto) sul dispositivo mobile
  static Future<File?> downloadAndSaveMedia({
    required String sensorName,
    required String payloadId,
  }) async {
    try {
      final String url = getMediaUrl(sensorName: sensorName, payloadId: payloadId);
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final directory = await getTemporaryDirectory();

        String extension = "jpg";
        final String lowerName = sensorName.toLowerCase();
        if (lowerName.contains('audio')) {
          extension = "mp3";
        } else if (lowerName.contains('video')) {
          extension = "mp4";
        }

        final filePath = '${directory.path}/media_${DateTime.now().millisecondsSinceEpoch}.$extension';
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