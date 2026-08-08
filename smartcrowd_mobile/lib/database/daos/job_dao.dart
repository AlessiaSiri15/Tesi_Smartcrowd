import 'package:floor/floor.dart';
import '../entities/job.dart';
import '../entities/network_info.dart';

@dao
abstract class JobDao {
  @Query('SELECT * FROM job WHERE id = :id')
  Future<Job?> findJobById(String id);

  // Trova l'attuale lavoro in corso (utile quando riapri l'app)
  @Query('SELECT * FROM job WHERE active = 1 LIMIT 1')
  Future<Job?> findActiveJob();

  @insert
  Future<void> insertJob(Job job);

  // Per aggiornare le booleane (es. quando l'utente finisce e mettiamo readyToRate = true)
  @update
  Future<void> updateJob(Job job);

  // Metodi per le info di rete
  @insert
  Future<void> insertNetworkInfo(NetworkInfo info);

  @Query('SELECT * FROM network_info WHERE job_id = :jobId')
  Future<List<NetworkInfo>> findNetworkInfoForJob(String jobId);
}