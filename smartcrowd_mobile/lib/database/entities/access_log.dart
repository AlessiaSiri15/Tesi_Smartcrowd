import 'package:floor/floor.dart';

@Entity(tableName: 'access_log')
class AccessLog {
  @PrimaryKey(autoGenerate: true)
  final int? id;

  final String workerId;
  final String? campaignID;
  final String? campaignIDMW;
  final String? slotId;
  final String? jobId;
  final String event;
  final String deviceType;
  final String? newStatus;
  final String ipApiResponse;
  final String timestamp;

  AccessLog({
    this.id,
    required this.workerId,
    this.campaignID,
    this.campaignIDMW,
    this.slotId,
    this.jobId,
    required this.event,
    required this.deviceType,
    this.newStatus,
    required this.ipApiResponse,
    required this.timestamp,
  });
}