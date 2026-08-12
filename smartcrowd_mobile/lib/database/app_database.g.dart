// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// **************************************************************************
// FloorGenerator
// **************************************************************************

abstract class $AppDatabaseBuilderContract {
  /// Adds migrations to the builder.
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations);

  /// Adds a database [Callback] to the builder.
  $AppDatabaseBuilderContract addCallback(Callback callback);

  /// Creates the database and initializes it.
  Future<AppDatabase> build();
}

// ignore: avoid_classes_with_only_static_members
class $FloorAppDatabase {
  /// Creates a database builder for a persistent database.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract databaseBuilder(String name) =>
      _$AppDatabaseBuilder(name);

  /// Creates a database builder for an in memory database.
  /// Information stored in an in memory database disappears when the process is killed.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract inMemoryDatabaseBuilder() =>
      _$AppDatabaseBuilder(null);
}

class _$AppDatabaseBuilder implements $AppDatabaseBuilderContract {
  _$AppDatabaseBuilder(this.name);

  final String? name;

  final List<Migration> _migrations = [];

  Callback? _callback;

  @override
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations) {
    _migrations.addAll(migrations);
    return this;
  }

  @override
  $AppDatabaseBuilderContract addCallback(Callback callback) {
    _callback = callback;
    return this;
  }

  @override
  Future<AppDatabase> build() async {
    final path = name != null
        ? await sqfliteDatabaseFactory.getDatabasePath(name!)
        : ':memory:';
    final database = _$AppDatabase();
    database.database = await database.open(
      path,
      _migrations,
      _callback,
    );
    return database;
  }
}

class _$AppDatabase extends AppDatabase {
  _$AppDatabase([StreamController<String>? listener]) {
    changeListener = listener ?? StreamController<String>.broadcast();
  }

  CampaignDao? _campaignDaoInstance;

  JobDao? _jobDaoInstance;

  DataRecordDao? _dataRecordDaoInstance;

  AccessLogDao? _accessLogDaoInstance;

  Future<sqflite.Database> open(
    String path,
    List<Migration> migrations, [
    Callback? callback,
  ]) async {
    final databaseOptions = sqflite.OpenDatabaseOptions(
      version: 1,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
        await callback?.onConfigure?.call(database);
      },
      onOpen: (database) async {
        await callback?.onOpen?.call(database);
      },
      onUpgrade: (database, startVersion, endVersion) async {
        await MigrationAdapter.runMigrations(
            database, startVersion, endVersion, migrations);

        await callback?.onUpgrade?.call(database, startVersion, endVersion);
      },
      onCreate: (database, version) async {
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `Campaign` (`id` TEXT NOT NULL, `campaignIDMW` TEXT NOT NULL, `title` TEXT NOT NULL, `description` TEXT NOT NULL, `campaignType` TEXT NOT NULL, `question` TEXT, `geojson` TEXT, `buffer` INTEGER, `begin` TEXT NOT NULL, `end` TEXT NOT NULL, `timeToComplete` TEXT NOT NULL, `totalJobs` INTEGER NOT NULL, PRIMARY KEY (`id`))');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `campaign_sensor` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `campaign_id` TEXT NOT NULL, `name` TEXT NOT NULL, `maxReadings` INTEGER NOT NULL, `timeInterval` INTEGER NOT NULL, `spaceInterval` INTEGER NOT NULL, `instruction` TEXT, FOREIGN KEY (`campaign_id`) REFERENCES `Campaign` (`id`) ON UPDATE NO ACTION ON DELETE NO ACTION)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `job` (`id` TEXT NOT NULL, `slotIDMW` TEXT NOT NULL, `workerIDMW` TEXT NOT NULL, `campaignID` TEXT NOT NULL, `campaignIDMW` TEXT NOT NULL, `active` INTEGER NOT NULL, `cancel` INTEGER NOT NULL, `readyToRate` INTEGER NOT NULL, `failed` INTEGER NOT NULL, `success` INTEGER NOT NULL, `answer` TEXT, `failReason` TEXT, FOREIGN KEY (`campaignID`) REFERENCES `Campaign` (`id`) ON UPDATE NO ACTION ON DELETE NO ACTION, PRIMARY KEY (`id`))');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `network_info` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `job_id` TEXT NOT NULL, `type` TEXT NOT NULL, `downlink` REAL, `rtt` INTEGER, FOREIGN KEY (`job_id`) REFERENCES `job` (`id`) ON UPDATE NO ACTION ON DELETE NO ACTION)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `data_record` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `job_id` TEXT NOT NULL, `sensor_name` TEXT NOT NULL, `timestamp` TEXT NOT NULL, `lat` REAL, `lng` REAL, `payload` TEXT NOT NULL, FOREIGN KEY (`job_id`) REFERENCES `job` (`id`) ON UPDATE NO ACTION ON DELETE NO ACTION)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `access_log` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `workerId` TEXT NOT NULL, `campaignID` TEXT, `campaignIDMW` TEXT, `slotId` TEXT, `jobId` TEXT, `event` TEXT NOT NULL, `deviceType` TEXT NOT NULL, `newStatus` TEXT, `ipApiResponse` TEXT NOT NULL, `timestamp` TEXT NOT NULL)');

        await callback?.onCreate?.call(database, version);
      },
    );
    return sqfliteDatabaseFactory.openDatabase(path, options: databaseOptions);
  }

  @override
  CampaignDao get campaignDao {
    return _campaignDaoInstance ??= _$CampaignDao(database, changeListener);
  }

  @override
  JobDao get jobDao {
    return _jobDaoInstance ??= _$JobDao(database, changeListener);
  }

  @override
  DataRecordDao get dataRecordDao {
    return _dataRecordDaoInstance ??= _$DataRecordDao(database, changeListener);
  }

  @override
  AccessLogDao get accessLogDao {
    return _accessLogDaoInstance ??= _$AccessLogDao(database, changeListener);
  }
}

class _$CampaignDao extends CampaignDao {
  _$CampaignDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _campaignInsertionAdapter = InsertionAdapter(
            database,
            'Campaign',
            (Campaign item) => <String, Object?>{
                  'id': item.id,
                  'campaignIDMW': item.campaignIDMW,
                  'title': item.title,
                  'description': item.description,
                  'campaignType': item.campaignType,
                  'question': item.question,
                  'geojson': item.geojson,
                  'buffer': item.buffer,
                  'begin': item.begin,
                  'end': item.end,
                  'timeToComplete': item.timeToComplete,
                  'totalJobs': item.totalJobs
                }),
        _campaignSensorInsertionAdapter = InsertionAdapter(
            database,
            'campaign_sensor',
            (CampaignSensor item) => <String, Object?>{
                  'id': item.id,
                  'campaign_id': item.campaignId,
                  'name': item.name,
                  'maxReadings': item.maxReadings,
                  'timeInterval': item.timeInterval,
                  'spaceInterval': item.spaceInterval,
                  'instruction': item.instruction
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<Campaign> _campaignInsertionAdapter;

  final InsertionAdapter<CampaignSensor> _campaignSensorInsertionAdapter;

  @override
  Future<Campaign?> findCampaignById(String id) async {
    return _queryAdapter.query('SELECT * FROM Campaign WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Campaign(
            id: row['id'] as String,
            campaignIDMW: row['campaignIDMW'] as String,
            title: row['title'] as String,
            description: row['description'] as String,
            campaignType: row['campaignType'] as String,
            question: row['question'] as String?,
            geojson: row['geojson'] as String?,
            buffer: row['buffer'] as int?,
            begin: row['begin'] as String,
            end: row['end'] as String,
            timeToComplete: row['timeToComplete'] as String,
            totalJobs: row['totalJobs'] as int),
        arguments: [id]);
  }

  @override
  Future<List<CampaignSensor>> findSensorsForCampaign(String campaignId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM campaign_sensor WHERE campaign_id = ?1',
        mapper: (Map<String, Object?> row) => CampaignSensor(
            id: row['id'] as int?,
            campaignId: row['campaign_id'] as String,
            name: row['name'] as String,
            maxReadings: row['maxReadings'] as int,
            timeInterval: row['timeInterval'] as int,
            spaceInterval: row['spaceInterval'] as int,
            instruction: row['instruction'] as String?),
        arguments: [campaignId]);
  }

  @override
  Future<void> insertCampaign(Campaign campaign) async {
    await _campaignInsertionAdapter.insert(campaign, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertCampaignSensors(List<CampaignSensor> sensors) async {
    await _campaignSensorInsertionAdapter.insertList(
        sensors, OnConflictStrategy.abort);
  }
}

class _$JobDao extends JobDao {
  _$JobDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _jobInsertionAdapter = InsertionAdapter(
            database,
            'job',
            (Job item) => <String, Object?>{
                  'id': item.id,
                  'slotIDMW': item.slotIDMW,
                  'workerIDMW': item.workerIDMW,
                  'campaignID': item.campaignID,
                  'campaignIDMW': item.campaignIDMW,
                  'active': item.active ? 1 : 0,
                  'cancel': item.cancel ? 1 : 0,
                  'readyToRate': item.readyToRate ? 1 : 0,
                  'failed': item.failed ? 1 : 0,
                  'success': item.success ? 1 : 0,
                  'answer': item.answer,
                  'failReason': item.failReason
                }),
        _networkInfoInsertionAdapter = InsertionAdapter(
            database,
            'network_info',
            (NetworkInfo item) => <String, Object?>{
                  'id': item.id,
                  'job_id': item.jobId,
                  'type': item.type,
                  'downlink': item.downlink,
                  'rtt': item.rtt
                }),
        _jobUpdateAdapter = UpdateAdapter(
            database,
            'job',
            ['id'],
            (Job item) => <String, Object?>{
                  'id': item.id,
                  'slotIDMW': item.slotIDMW,
                  'workerIDMW': item.workerIDMW,
                  'campaignID': item.campaignID,
                  'campaignIDMW': item.campaignIDMW,
                  'active': item.active ? 1 : 0,
                  'cancel': item.cancel ? 1 : 0,
                  'readyToRate': item.readyToRate ? 1 : 0,
                  'failed': item.failed ? 1 : 0,
                  'success': item.success ? 1 : 0,
                  'answer': item.answer,
                  'failReason': item.failReason
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<Job> _jobInsertionAdapter;

  final InsertionAdapter<NetworkInfo> _networkInfoInsertionAdapter;

  final UpdateAdapter<Job> _jobUpdateAdapter;

  @override
  Future<Job?> findJobById(String id) async {
    return _queryAdapter.query('SELECT * FROM job WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Job(
            id: row['id'] as String,
            slotIDMW: row['slotIDMW'] as String,
            workerIDMW: row['workerIDMW'] as String,
            campaignID: row['campaignID'] as String,
            campaignIDMW: row['campaignIDMW'] as String,
            active: (row['active'] as int) != 0,
            cancel: (row['cancel'] as int) != 0,
            readyToRate: (row['readyToRate'] as int) != 0,
            failed: (row['failed'] as int) != 0,
            success: (row['success'] as int) != 0,
            answer: row['answer'] as String?,
            failReason: row['failReason'] as String?),
        arguments: [id]);
  }

  @override
  Future<Job?> findActiveJob() async {
    return _queryAdapter.query('SELECT * FROM job WHERE active = 1 LIMIT 1',
        mapper: (Map<String, Object?> row) => Job(
            id: row['id'] as String,
            slotIDMW: row['slotIDMW'] as String,
            workerIDMW: row['workerIDMW'] as String,
            campaignID: row['campaignID'] as String,
            campaignIDMW: row['campaignIDMW'] as String,
            active: (row['active'] as int) != 0,
            cancel: (row['cancel'] as int) != 0,
            readyToRate: (row['readyToRate'] as int) != 0,
            failed: (row['failed'] as int) != 0,
            success: (row['success'] as int) != 0,
            answer: row['answer'] as String?,
            failReason: row['failReason'] as String?));
  }

  @override
  Future<List<NetworkInfo>> findNetworkInfoForJob(String jobId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM network_info WHERE job_id = ?1',
        mapper: (Map<String, Object?> row) => NetworkInfo(
            id: row['id'] as int?,
            jobId: row['job_id'] as String,
            type: row['type'] as String,
            downlink: row['downlink'] as double?,
            rtt: row['rtt'] as int?),
        arguments: [jobId]);
  }

  @override
  Future<void> insertJob(Job job) async {
    await _jobInsertionAdapter.insert(job, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertNetworkInfo(NetworkInfo info) async {
    await _networkInfoInsertionAdapter.insert(info, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateJob(Job job) async {
    await _jobUpdateAdapter.update(job, OnConflictStrategy.abort);
  }
}

class _$DataRecordDao extends DataRecordDao {
  _$DataRecordDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _dataRecordInsertionAdapter = InsertionAdapter(
            database,
            'data_record',
            (DataRecord item) => <String, Object?>{
                  'id': item.id,
                  'job_id': item.jobId,
                  'sensor_name': item.sensorName,
                  'timestamp': item.timestamp,
                  'lat': item.lat,
                  'lng': item.lng,
                  'payload': item.payload
                }),
        _dataRecordDeletionAdapter = DeletionAdapter(
            database,
            'data_record',
            ['id'],
            (DataRecord item) => <String, Object?>{
                  'id': item.id,
                  'job_id': item.jobId,
                  'sensor_name': item.sensorName,
                  'timestamp': item.timestamp,
                  'lat': item.lat,
                  'lng': item.lng,
                  'payload': item.payload
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<DataRecord> _dataRecordInsertionAdapter;

  final DeletionAdapter<DataRecord> _dataRecordDeletionAdapter;

  @override
  Future<List<DataRecord>> findRecordsForJob(String jobId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM data_record WHERE job_id = ?1',
        mapper: (Map<String, Object?> row) => DataRecord(
            id: row['id'] as int?,
            jobId: row['job_id'] as String,
            sensorName: row['sensor_name'] as String,
            timestamp: row['timestamp'] as String,
            lat: row['lat'] as double?,
            lng: row['lng'] as double?,
            payload: row['payload'] as String),
        arguments: [jobId]);
  }

  @override
  Future<void> deleteRecordsForJob(String jobId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM data_record WHERE job_id = ?1',
        arguments: [jobId]);
  }

  @override
  Future<void> insertDataRecord(DataRecord record) async {
    await _dataRecordInsertionAdapter.insert(record, OnConflictStrategy.abort);
  }

  @override
  Future<void> deleteDataRecord(DataRecord record) async {
    await _dataRecordDeletionAdapter.delete(record);
  }
}

class _$AccessLogDao extends AccessLogDao {
  _$AccessLogDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _accessLogInsertionAdapter = InsertionAdapter(
            database,
            'access_log',
            (AccessLog item) => <String, Object?>{
                  'id': item.id,
                  'workerId': item.workerId,
                  'campaignID': item.campaignID,
                  'campaignIDMW': item.campaignIDMW,
                  'slotId': item.slotId,
                  'jobId': item.jobId,
                  'event': item.event,
                  'deviceType': item.deviceType,
                  'newStatus': item.newStatus,
                  'ipApiResponse': item.ipApiResponse,
                  'timestamp': item.timestamp
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<AccessLog> _accessLogInsertionAdapter;

  @override
  Future<List<AccessLog>> findAllLogs() async {
    return _queryAdapter.queryList('SELECT * FROM access_log',
        mapper: (Map<String, Object?> row) => AccessLog(
            id: row['id'] as int?,
            workerId: row['workerId'] as String,
            campaignID: row['campaignID'] as String?,
            campaignIDMW: row['campaignIDMW'] as String?,
            slotId: row['slotId'] as String?,
            jobId: row['jobId'] as String?,
            event: row['event'] as String,
            deviceType: row['deviceType'] as String,
            newStatus: row['newStatus'] as String?,
            ipApiResponse: row['ipApiResponse'] as String,
            timestamp: row['timestamp'] as String));
  }

  @override
  Future<void> deleteAllLogs() async {
    await _queryAdapter.queryNoReturn('DELETE FROM access_log');
  }

  @override
  Future<void> insertAccessLog(AccessLog log) async {
    await _accessLogInsertionAdapter.insert(log, OnConflictStrategy.abort);
  }
}
