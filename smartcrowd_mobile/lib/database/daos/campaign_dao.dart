import 'package:floor/floor.dart';
import '../entities/campaign.dart';
import '../entities/campaign_sensor.dart';

@dao
abstract class CampaignDao {
  // Trova una campagna specifica tramite il suo ID
  @Query('SELECT * FROM Campaign WHERE id = :id')
  Future<Campaign?> findCampaignById(String id);

  // Inserisce la campagna nel database locale
  @insert
  Future<void> insertCampaign(Campaign campaign);

  // Recupera tutti i sensori richiesti per una specifica campagna
  @Query('SELECT * FROM campaign_sensor WHERE campaign_id = :campaignId')
  Future<List<CampaignSensor>> findSensorsForCampaign(String campaignId);

  // Inserisce la lista dei sensori
  @insert
  Future<void> insertCampaignSensors(List<CampaignSensor> sensors);
}