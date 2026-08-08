import 'package:floor/floor.dart';
import 'job.dart';

@Entity(
  tableName: 'network_info',
  foreignKeys: [
    ForeignKey(
      childColumns: ['job_id'],
      parentColumns: ['id'],
      entity: Job,
    )
  ],
)
class NetworkInfo {
  @PrimaryKey(autoGenerate: true)
  final int? id;

  @ColumnInfo(name: 'job_id')
  final String jobId;

  final String type;
  final double? downlink;
  final int? rtt;

  NetworkInfo({
    this.id,
    required this.jobId,
    required this.type,
    this.downlink,
    this.rtt,
  });
}