import 'package:hive/hive.dart';

class OfflineCacheService {
  // Accediamo alla scatola (box) aperta nel main.dart
  static final _box = Hive.box('offline_sensor_cache');

  // 1. Salva la lettura in locale (Cache temporanea)
  static Future<void> saveReadingLocally(String jobId, Map<String, dynamic> readingData) async {
    // Recupera la lista esistente o ne crea una nuova
    List<dynamic> existingReadings = List.from(_box.get(jobId, defaultValue: []));
    existingReadings.add(readingData);

    // Salva nel database locale associato al jobId
    await _box.put(jobId, existingReadings);
    print("💾 Dato salvato temporaneamente in locale per il job: $jobId");
  }

  // 2. Recupera i dati salvati in locale
  static List<dynamic> getLocalReadings(String jobId) {
    return List.from(_box.get(jobId, defaultValue: []));
  }

  // 3. Cancella i dati locali UNA VOLTA SINCRONIZZATI con successo con il server
  static Future<void> clearLocalReadings(String jobId) async {
    await _box.delete(jobId);
    print("🗑️ Cache locale pulita per il job: $jobId (Sincronizzato con il server!)");
  }
}