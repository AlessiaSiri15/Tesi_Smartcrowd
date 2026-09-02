import 'package:hive/hive.dart';

/// [OfflineCacheService]
/// Servizio di caching locale basato su Hive per garantire la persistenza
/// offline dei dati raccolti dai sensori e la gestione dello stato temporale delle missioni.
class OfflineCacheService {
  // Istanza del box Hive pre-aperto per la memorizzazione della cache locale dei sensori
  static final _box = Hive.box('offline_sensor_cache');

  /// Salva temporaneamente una nuova lettura di un sensore all'interno della cache locale
  /// associata all'identificativo univoco del job ([jobId]).
  static Future<void> saveReadingLocally(String jobId, Map<String, dynamic> readingData) async {
    List<dynamic> existingReadings = List.from(_box.get(jobId, defaultValue: []));
    existingReadings.add(readingData);
    await _box.put(jobId, existingReadings);
    print("💾 Dato salvato temporaneamente in locale per il job: $jobId");
  }

  /// Recupera l'elenco di tutte le letture salvate offline in precedenza per uno specifico job.
  static List<dynamic> getLocalReadings(String jobId) {
    return List.from(_box.get(jobId, defaultValue: []));
  }

  /// Elimina dalla cache locale le letture associate al job, invocato solitamente
  /// in seguito a una sincronizzazione riuscita con il server remoto.
  static Future<void> clearLocalReadings(String jobId) async {
    await _box.delete(jobId);
    print("🗑️ Cache locale pulita per il job: $jobId (Sincronizzato con il server!)");
  }

  // --- NUOVI METODI PER IL TIMER PERSISTENTE ---

  /// Salva in modo persistente l'orario di scadenza (timestamp in millisecondi) associato a una chiave specifica.
  static Future<void> saveLocalDeadline(String key, int timestamp) async {
    await _box.put(key, timestamp);
  }

  /// Recupera l'orario di scadenza salvato in precedenza per garantire la continuità del timer anche dopo il riavvio dell'app.
  static int? getLocalDeadline(String key) {
    return _box.get(key);
  }

  /// Cancella il riferimento alla scadenza temporale quando la missione giunge al termine o viene annullata.
  static Future<void> clearLocalDeadline(String key) async {
    await _box.delete(key);
  }

  /// Pulisce completamente tutta la cache locale (sia letture dei sensori che deadline) associata a un job.
  static Future<void> clearJobCompletely(String jobId, List<dynamic> sensors) async {
    // 1. Cancella la deadline del timer
    await clearLocalDeadline("${jobId}_deadline");

    // 2. Cancella le letture per ogni sensore della campagna
    for (var sensor in sensors) {
      final name = sensor['name'] ?? 'sensor';
      await clearLocalReadings("${jobId}_$name");
    }
    print("🧹 [CACHE] Pulizia totale completata per il job: $jobId");
  }
}