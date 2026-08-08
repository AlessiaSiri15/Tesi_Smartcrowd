import 'package:floor/floor.dart';
import 'campaign.dart';

@Entity(
  tableName: 'campaign_sensor',
  foreignKeys: [
    ForeignKey(
      childColumns: ['campaign_id'],
      parentColumns: ['id'],
      entity: Campaign,
    )
  ],
)
class CampaignSensor {
  @PrimaryKey(autoGenerate: true)
  final int? id;

  @ColumnInfo(name: 'campaign_id')
  final String campaignId;

  final String name;
  final int maxReadings;
  final int timeInterval;
  final int spaceInterval;
  final String? instruction;

  CampaignSensor({
    this.id,
    required this.campaignId,
    required this.name,
    required this.maxReadings,
    required this.timeInterval,
    required this.spaceInterval,
    this.instruction,
  });
}