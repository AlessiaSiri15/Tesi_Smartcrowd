// app_database.dart
import 'dart:async';
import 'package:floor/floor.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

// 1. Importiamo le Entità
import 'entities/campaign.dart';
import 'entities/campaign_sensor.dart';
import 'entities/job.dart';
import 'entities/network_info.dart';
import 'entities/data_record.dart';
import 'entities/access_log.dart';

// 2. Importiamo i DAO
import 'daos/campaign_dao.dart';
import 'daos/job_dao.dart';
import 'daos/data_record_dao.dart';
import 'daos/access_log_dao.dart';

// 3. Direttiva per il file autogenerato
// ATTENZIONE: Il tuo editor segnerà questa riga in rosso finché non lanceremo il comando nel terminale. È normalissimo!
part 'app_database.g.dart';

// 4. Annotazione con l'elenco esatto di tutte le entità e la versione del DB
@Database(version: 1, entities: [
  Campaign,
  CampaignSensor,
  Job,
  NetworkInfo,
  DataRecord,
  AccessLog
])
abstract class AppDatabase extends FloorDatabase {
  // 5. I "getter" che useremo nell'app per accedere alle query
  CampaignDao get campaignDao;
  JobDao get jobDao;
  DataRecordDao get dataRecordDao;
  AccessLogDao get accessLogDao;
}