import 'package:floor/floor.dart';
import 'campaign.dart';

@Entity(
  tableName: 'job',
  foreignKeys: [
    ForeignKey(
      childColumns: ['campaignID'],
      parentColumns: ['id'],
      entity: Campaign,
    )
  ],
)
class Job {
  @primaryKey
  final String id;

  final String slotIDMW;
  final String workerIDMW;
  final String campaignID;
  final String campaignIDMW;

  final bool active;
  final bool cancel;
  final bool readyToRate;
  final bool failed;
  final bool success;

  final String? answer;
  final String? failReason;

  Job({
    required this.id,
    required this.slotIDMW,
    required this.workerIDMW,
    required this.campaignID,
    required this.campaignIDMW,
    required this.active,
    required this.cancel,
    required this.readyToRate,
    required this.failed,
    required this.success,
    this.answer,
    this.failReason,
  });
}