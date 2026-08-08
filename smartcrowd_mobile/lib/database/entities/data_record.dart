import 'package:floor/floor.dart';
import 'job.dart';

@Entity(
  tableName: 'data_record',
  foreignKeys: [
    ForeignKey(
      childColumns: ['job_id'],
      parentColumns: ['id'],
      entity: Job,
    )
  ],
)
class DataRecord {
  @PrimaryKey(autoGenerate: true)
  final int? id;

  @ColumnInfo(name: 'job_id')
  final String jobId;

  @ColumnInfo(name: 'sensor_name')
  final String sensorName;

  final String timestamp;
  final double? lat;
  final double? lng;
  final String payload; // Qui salverai il JSON o l'ID GridFS come stringa

  DataRecord({
    this.id,
    required this.jobId,
    required this.sensorName,
    required this.timestamp,
    this.lat,
    this.lng,
    required this.payload,
  });
}