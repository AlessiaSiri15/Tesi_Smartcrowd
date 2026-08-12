import 'package:floor/floor.dart';
import '../entities/data_record.dart';

@dao
abstract class DataRecordDao {
  @insert
  Future<void> insertDataRecord(DataRecord record);
// Elimina un singolo record specifico (per il tasto cestino)
  @delete
  Future<void> deleteDataRecord(DataRecord record);
  // Prende tutti i record raccolti per creare il JSON da inviare
  @Query('SELECT * FROM data_record WHERE job_id = :jobId')
  Future<List<DataRecord>> findRecordsForJob(String jobId);

  // Pulisce la memoria locale dopo un invio riuscito
  @Query('DELETE FROM data_record WHERE job_id = :jobId')
  Future<void> deleteRecordsForJob(String jobId);
}