import 'package:hive/hive.dart';

class OfflineCacheService {
  static final _box = Hive.box('offline_sensor_cache');

  static Future<void> saveReadingLocally(String jobId, Map<String, dynamic> readingData) async {
    List<dynamic> existingReadings = List.from(_box.get(jobId, defaultValue: []));
    existingReadings.add(readingData);
    await _box.put(jobId, existingReadings);
    print("💾 Dato salvato temporaneamente in locale per il job: $jobId");
  }

  static List<dynamic> getLocalReadings(String jobId) {
    return List.from(_box.get(jobId, defaultValue: []));
  }

  static Future<void> clearLocalReadings(String jobId) async {
    await _box.delete(jobId);
    print("🗑️ Cache locale pulita per il job: $jobId (Sincronizzato con il server!)");
  }

  // --- NUOVI METODI PER IL TIMER PERSISTENTE ---

  // Salva l'orario di scadenza in millisecondi
  static Future<void> saveLocalDeadline(String key, int timestamp) async {
    await _box.put(key, timestamp);
  }

  // Recupera l'orario di scadenza salvato
  static int? getLocalDeadline(String key) {
    return _box.get(key);
  }

  // Cancella la scadenza quando la missione finisce o scade
  static Future<void> clearLocalDeadline(String key) async {
    await _box.delete(key);
  }
}