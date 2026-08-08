import 'package:floor/floor.dart';
import '../entities/access_log.dart';

@dao
abstract class AccessLogDao {
  @insert
  Future<void> insertAccessLog(AccessLog log);

  // Recupera tutti i log da inviare al server
  @Query('SELECT * FROM access_log')
  Future<List<AccessLog>> findAllLogs();

  // Pulisce i log dopo averli inviati
  @Query('DELETE FROM access_log')
  Future<void> deleteAllLogs();
}