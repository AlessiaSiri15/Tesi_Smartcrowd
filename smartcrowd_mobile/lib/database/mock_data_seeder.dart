import 'app_database.dart';
import 'entities/campaign.dart';
import 'entities/campaign_sensor.dart';
import 'entities/job.dart';

class MockDataSeeder {
  static Future<void> seedDatabase(AppDatabase database) async {
    // 1. Controlliamo se esiste già una campagna per evitare duplicati ad ogni avvio
    final existingCampaign = await database.campaignDao.findCampaignById("60d5ec49f1b2c8b1f8e4e1a1");
    if (existingCampaign != null) {
      print("Dati mock già presenti nel database. Skip seeder.");
      return;
    }

    print("Popolamento del database con i dati Mock in corso...");

    // 2. Creiamo la Campagna Mock
    final mockCampaign = Campaign(
      id: "60d5ec49f1b2c8b1f8e4e1a1",
      campaignIDMW: "MW_CAMP_98765",
      title: "Monitoraggio del traffico urbano",
      description: "Abbiamo bisogno di raccogliere dati sul livello di traffico e rumore nella tua zona. Assicurati di inquadrare bene la strada e registrare l'audio circostante.",
      campaignType: "Pos",
      question: "Quanti veicoli pesanti (camion/autobus) hai visto passare mentre registravi?",
      geojson: '{"type":"Polygon","coordinates":[[[-122.090, 37.425], [-122.080, 37.425], [-122.080, 37.415], [-122.090, 37.415], [-122.090, 37.425]]]}',
      begin: "2026-08-01T00:00:00.000Z",
      end: "2026-08-31T23:59:59.000Z",
      timeToComplete: "00:10:00",
      totalJobs: 20,
    );
    await database.campaignDao.insertCampaign(mockCampaign);

    // 3. Creiamo i Sensori Mock richiesti
    final mockSensors = [
      // --- MULTIMEDIA ---
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "Photo",
        maxReadings: 2,
        timeInterval: 10,
        spaceInterval: 0,
        instruction: "Fai una foto nitida della carreggiata.",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "Audio",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra 10 secondi di audio ambientale.",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "Video",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra un breve video dell'area circostante.",
      ),

      // --- SENSORI INERZIALI BASE ---
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "Accelerometer",
        maxReadings: 2,
        timeInterval: 10,
        spaceInterval: 0,
        instruction: "Registra l'accelerometro per misurare le forze (inclusa la gravità).",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "Gyroscope",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra il giroscopio per misurare la rotazione del dispositivo.",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "Magnetometer",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra il campo magnetico terrestre.",
      ),

      // --- SENSORI AMBIENTALI ---
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "AmbientLightSensor",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra il livello di luminosità dell'ambiente (in Lux).",
      ),

      // --- SENSORI AVANZATI (DERIVATI) ---
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "GravitySensor",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra il vettore della forza di gravità terrestre.",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "LinearAccelerationSensor",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra l'accelerazione del telefono escludendo la gravità.",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "RelativeOrientationSensor",
        maxReadings: 2,
        timeInterval: 10,
        spaceInterval: 0,
        instruction: "Registra l'orientamento relativo (Beccheggio, Rollio, Imbardata).",
      ),
      CampaignSensor(
        campaignId: mockCampaign.id,
        name: "AbsoluteOrientationSensor",
        maxReadings: 1,
        timeInterval: 0,
        spaceInterval: 0,
        instruction: "Registra l'orientamento assoluto rispetto al Nord Magnetico.",
      ),
    ];
    await database.campaignDao.insertCampaignSensors(mockSensors);

    // 4. Creiamo il Job Mock assegnato al Worker
    final mockJob = Job(
      id: "65c3d2e1f1b2c8b1f8e4e999",
      slotIDMW: "SLOT_001",
      workerIDMW: "MW_WORKER_12345",
      campaignID: mockCampaign.id,
      campaignIDMW: mockCampaign.campaignIDMW,
      active: true, // Il job è in corso
      cancel: false,
      readyToRate: false,
      failed: false,
      success: false,
      answer: null,
      failReason: null,
    );
    await database.jobDao.insertJob(mockJob);

    print("Database popolato con successo!");
  }
}