import 'dart:async';
import 'dart:io';
import 'package:smartcrowd_mobile/screens/welcome_screen.dart';

import '../widgets/media_preview_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../services/sensor_service.dart';
import '../database/app_database.dart';
import '../database/entities/campaign.dart';
import '../database/entities/campaign_sensor.dart';
import '../database/entities/job.dart';
import '../database/entities/data_record.dart';
import '../services/api_service.dart';
class TaskScreen extends StatefulWidget {
  final AppDatabase database;
  final Job job;
  final Campaign campaign;
  final List<CampaignSensor> sensors;

  const TaskScreen({
    Key? key,
    required this.database,
    required this.job,
    required this.campaign,
    required this.sensors,
  }) : super(key: key);

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final SensorService _sensorService = SensorService();
  Map<String, List<DataRecord>> _collectedData = {};

  final TextEditingController _questionController = TextEditingController();
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStream;

  Timer? _timer;
  Duration _remainingTime = const Duration(minutes: 30);

  // --- ISTANZA NOTIFICHE LOCALI ---
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initNotifications();
    _initMissionTimer();
    _startLocationStream();

    // Chiamiamo il netturbino. Quando ha finito (.then), carichiamo i dati!
    _cleanOrphanData().then((_) {
      _loadExistingRecords();
    });
  }


  @override
  void dispose() {
    _timer?.cancel();
    _positionStream?.cancel();
    _questionController.dispose();
    super.dispose();
  }

  // =========================================================================
  // MOTORE DELLE NOTIFICHE IN BACKGROUND
  // =========================================================================
  Future<void> _initNotifications() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);

    // FIX: Ora richiede il parametro nominato "settings:"
    await _flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();
  }

  Future<void> _scheduleTimeoutNotification(Duration totalRemainingTime) async {
    // TEST: Suonerà esattamente 1 minuto dopo l'avvio della missione
    final notifyDuration = totalRemainingTime - const Duration(minutes: 5);

    if (notifyDuration.inSeconds > 0) {
      final scheduledDate = tz.TZDateTime.now(tz.local).add(notifyDuration);

      try {
        await _flutterLocalNotificationsPlugin.zonedSchedule(
          id: 0,
          title: 'Scadenza Missione!',
          body: 'Mancano meno di 5 minuti alla fine del tempo limite. Affrettati!',
          scheduledDate: scheduledDate,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'timer_channel',
              'Timer Missione',
              channelDescription: 'Avvisi per la scadenza della missione',
              importance: Importance.max,
              priority: Priority.high,
              color: Colors.red,
              icon: '@mipmap/ic_launcher',
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
        debugPrint("Prenotazione consegnata ad Android per le ore: $scheduledDate");
      } catch (e) {
        debugPrint("Errore blocco Android sui timer esatti: $e");
      }
    }
  }


  Future<void> _cancelNotification() async {
    await _flutterLocalNotificationsPlugin.cancel(id:0);
  }
  Future<void> _cleanOrphanData() async {
    // 1. Cerca se ci sono dati vecchi di questa missione nel database
    final oldRecords = await widget.database.dataRecordDao.findRecordsForJob(widget.job.id);

    if (oldRecords.isNotEmpty) {
      debugPrint("Trovati vecchi dati. Pulizia memoria in corso...");

      // 2. Distrugge i file fisici (.jpg, .mp4, .csv) dalla memoria del telefono
      for (var record in oldRecords) {
        try {
          final file = File(record.payload);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          debugPrint("Errore eliminazione file fisico: $e");
        }
      }

      // 3. Cancella i record dal Database Floor
      await widget.database.dataRecordDao.deleteRecordsForJob(widget.job.id);
    }
  }
  // =========================================================================
  // CARICAMENTO DAL DB LOCALE FLOOR
  // =========================================================================
  Future<void> _loadExistingRecords() async {
    Map<String, List<DataRecord>> freshData = {};
    for (var sensor in widget.sensors) {
      freshData[sensor.name] = [];
    }

    final records = await widget.database.dataRecordDao.findRecordsForJob(widget.job.id);

    for (var record in records) {
      if (freshData.containsKey(record.sensorName)) {
        freshData[record.sensorName]!.add(record);
      }
    }

    if (mounted) {
      setState(() {
        _collectedData = freshData;
      });
    }
  }

  // =========================================================================
  // MOTORE DEL TEMPO E SPAZIO
  // =========================================================================
  void _initMissionTimer() {
    String timeStr = widget.campaign.timeToComplete;
    if (timeStr.contains(':')) {
      List<String> parts = timeStr.split(':');
      if (parts.length == 3) {
        _remainingTime = Duration(hours: int.tryParse(parts[0]) ?? 0, minutes: int.tryParse(parts[1]) ?? 0, seconds: int.tryParse(parts[2]) ?? 0);
      } else if (parts.length == 2) {
        _remainingTime = Duration(minutes: int.tryParse(parts[0]) ?? 0, seconds: int.tryParse(parts[1]) ?? 0);
      }
    } else {
      _remainingTime = Duration(minutes: int.tryParse(timeStr) ?? 30);
    }

    // Programma la notifica basandosi sul tempo iniziale
    _scheduleTimeoutNotification(_remainingTime);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        setState(() => _remainingTime -= const Duration(seconds: 1));
      } else {
        _timer?.cancel();
        _showTimeoutDialog();
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return duration.inHours > 0 ? "${duration.inHours}:$minutes:$seconds" : "$minutes:$seconds";
  }

  void _startLocationStream() {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 1,
    );
    _positionStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen((Position position) {
      if (mounted) setState(() => _currentPosition = position);
    });
  }

  bool _isSensorReady(CampaignSensor sensor) {
    List<DataRecord> items = _collectedData[sensor.name] ?? [];
    if (items.isEmpty) return true;

    DataRecord lastItem = items.last;
    DateTime lastTime = DateTime.parse(lastItem.timestamp);

    if (sensor.timeInterval > 0) {
      int elapsedSeconds = DateTime.now().difference(lastTime).inSeconds;
      if (elapsedSeconds < sensor.timeInterval) return false;
    }

    if (_currentPosition != null && sensor.spaceInterval > 0 && lastItem.lat != null && lastItem.lng != null) {
      double distance = Geolocator.distanceBetween(
        lastItem.lat!, lastItem.lng!,
        _currentPosition!.latitude, _currentPosition!.longitude,
      );
      if (distance < sensor.spaceInterval) return false;
    }

    return true;
  }

  // =========================================================================
  // SALVATAGGIO E CANCELLAZIONE REALE NEL DATABASE
  // =========================================================================
  Future<bool> _checkAndRequestPermissions(String sensorName) async {
    String name = sensorName.toLowerCase();
    bool isGranted = true;

    if (name.contains('photo')) {
      isGranted = await Permission.camera.request().isGranted;
    } else if (name.contains('video')) {
      bool cam = await Permission.camera.request().isGranted;
      bool mic = await Permission.microphone.request().isGranted;
      isGranted = cam && mic;
    } else if (name.contains('audio')) {
      isGranted = await Permission.microphone.request().isGranted;
    }

    if (!isGranted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permesso negato!'), backgroundColor: Colors.red));
    }
    return isGranted;
  }

  Future<void> _executeTask(CampaignSensor sensor) async {
    // 1. Controlla i permessi usando il servizio esterno
    bool hasPermission = await _sensorService.checkAndRequestPermissions(sensor.name, context);
    if (!hasPermission) return;

    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ricerca posizione GPS in corso...')));
      return;
    }

    String? savedFilePath;
    String sensorType = sensor.name.toLowerCase();

    try {
      // 2. Chiediamo al servizio di fare l'acquisizione in base al nome
      if (sensorType.contains('photo')) {
        savedFilePath = await _sensorService.capturePhoto();
      } else if (sensorType.contains('video')) {
        savedFilePath = await _sensorService.captureVideo();
      } else if (sensorType.contains('audio')) {
        savedFilePath = await _sensorService.captureAudioDialog(context);
      } else {
        savedFilePath = await _sensorService.captureHardwareSensor(sensorType, context);
      }

      // 3. Se il file è stato salvato, lo scriviamo nel DB Floor!
      if (savedFilePath != null) {
        final newRecord = DataRecord(
          jobId: widget.job.id,
          sensorName: sensor.name,
          timestamp: DateTime.now().toIso8601String(),
          lat: _currentPosition!.latitude,
          lng: _currentPosition!.longitude,
          payload: savedFilePath,
        );

        await widget.database.dataRecordDao.insertDataRecord(newRecord);
        await _loadExistingRecords();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dato acquisito con successo!'), backgroundColor: Colors.green));
        }
      }
    } catch (e) {
      debugPrint("Errore durante l'acquisizione: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _deleteCollectedItem(DataRecord record) async {
    try {
      final file = File(record.payload);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint("Errore eliminazione file fisico: $e");
    }

    await widget.database.dataRecordDao.deleteDataRecord(record);
    await _loadExistingRecords();
  }
// Apre il popup corretto in base all'estensione del file
  void _openPreview(String filePath) {
    final path = filePath.toLowerCase();

    if (path.endsWith('.jpg') || path.endsWith('.png')) {
      showDialog(context: context, builder: (_) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.file(File(filePath)),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Chiudi"))
        ]),
      ));
    } else if (path.endsWith('.mp4')) {
      showDialog(context: context, builder: (_) => VideoPlayerDialog(file: File(filePath)));
    } else if (path.endsWith('.m4a') || path.endsWith('.mp3')) {
      showDialog(context: context, builder: (_) => AudioPlayerDialog(file: File(filePath)));

      // ECCO LA PARTE NUOVA PER I JSON!
    } else if (path.endsWith('.json')) {
      showDialog(context: context, builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Dato Acquisito", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
                const Divider(),
                const SizedBox(height: 10),
                // Legge e mostra il testo del file JSON
                Text(File(filePath).readAsStringSync(), style: const TextStyle(fontFamily: 'monospace', fontSize: 14)),
                const SizedBox(height: 20),
                Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: () => Navigator.pop(context), child: const Text("CHIUDI"))
                )
              ]),
        ),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Anteprima non disponibile per questo file.')));
    }
  }

  // =========================================================================
  // DIALOG E CHIUSURA
  // =========================================================================
  Future<void> _showExitConfirmation() async {
    final bool? shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annullare la missione?'),
        content: const Text('Se esci ora perderai tutti i dati raccolti finora.\nSei sicuro di voler annullare il lavoro?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('NO, CONTINUA')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('SÌ, ANNULLA'),
          ),
        ],
      ),
    );
    if (shouldExit == true && mounted) {
      await _cancelNotification(); // 2. Cancella la notifica se l'utente annulla il lavoro
      await widget.database.dataRecordDao.deleteRecordsForJob(widget.job.id);
      Navigator.of(context).pop();
    }
  }

  void _showTimeoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Tempo Scaduto!'),
        content: const Text('Il tempo limite per questa missione è terminato. Il lavoro sarà annullato.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          ElevatedButton(
            onPressed: () async {
              await widget.database.dataRecordDao.deleteRecordsForJob(widget.job.id);
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('TORNA ALLA MAPPA'),
          ),
        ],
      ),
    );
  }
// =========================================================================
  // GESTIONE UI PER L'INVIO DEI DATI (Usa ApiService)
  // =========================================================================
  Future<void> _submitData() async {
    int totalCollected = _collectedData.values.fold(0, (sum, list) => sum + list.length);

    // 1. Controlla se c'è effettivamente qualcosa da inviare
    if (totalCollected == 0 && (widget.campaign.question == null || _questionController.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nessun dato raccolto da inviare!'))
      );
      return;
    }

    // 2. Chiedi conferma all'utente
    bool? confirmSubmit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Inviare i dati?'),
        content: Text('Hai completato $totalCollected task.\nVuoi concludere e inviare la missione al server?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('ANNULLA')
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white
            ),
            child: const Text('CONFERMA E INVIA'),
          ),
        ],
      ),
    );

    if (confirmSubmit != true) return;

    /// 3. Mostra la schermata di caricamento (bloccando l'interazione)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text("Invio dati al server in corso..."),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // 🚀 4. CHIAMA IL NOSTRO SERVIZIO DI RETE!
      // (Qui deleghiamo tutto il lavoro sporco ad api_service.dart)
      await ApiService.submitMission(
        jobId: widget.job.id.toString(), // Assicurati che l'id del job si chiami così nel tuo modello Job
        collectedData: _collectedData,
        answer: _questionController.text,
      );

      // Se il codice arriva qui, l'invio è andato a buon fine!
      if (!mounted) return;
      Navigator.of(context).pop(); // Chiude il popup di caricamento

      await _cancelNotification();
      await _cleanOrphanData(); // Puliamo la memoria del telefono dai file temporanei

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Missione completata con successo! 🚀'),
              backgroundColor: Colors.green
          )
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          // ⚠️ ATTENZIONE: Inserisci qui il nome esatto della tua classe iniziale
          // (es. WelcomeScreen, HomeScreen, ecc.)
          builder: (context) => WelcomeScreen(database: widget.database),
        ),
            (Route<dynamic> route) => false, // Questo comando distrugge tutte le schermate precedenti!
      );

    } catch (e) {
      // 5. In caso di errore (es. server spento, o errore 500)
      if (mounted) {
        Navigator.of(context).pop(); // Chiude il popup di caricamento
        debugPrint("Errore durante l'invio: $e");
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Errore: $e'),
                backgroundColor: Colors.red
            )
        );
      }
    }
  }
 /* Future<void> _submitData() async {
    int totalCollected = _collectedData.values.fold(0, (sum, list) => sum + list.length);

    bool? confirmSubmit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Inviare i dati?'),
        content: Text('Hai completato $totalCollected task in totale.\nVuoi concludere e inviare la missione al server?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('ANNULLA')),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700], foregroundColor: Colors.white),
            child: const Text('CONFERMA E INVIA'),
          ),
        ],
      ),
    );

    if (confirmSubmit == true) {
      debugPrint("Invio dati...");
      await _cancelNotification(); // 3. Cancella la notifica se il lavoro viene completato con successo
      await widget.database.dataRecordDao.deleteRecordsForJob(widget.job.id);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dati inviati con successo!')));
      Navigator.of(context).pop();
    }
  }*/

  // =========================================================================
  // WIDGET BUILDER
  // =========================================================================
  IconData _getSensorIcon(String sensorName) {
    switch (sensorName.toLowerCase()) {
      case 'photo': return Icons.camera_alt;
      case 'audio': return Icons.mic;
      case 'video': return Icons.videocam;
      default: return Icons.sensors;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isTimeRunningOut = _remainingTime.inMinutes < 5;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showExitConfirmation();
      },
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Text("Raccolta Dati"),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _showExitConfirmation,
          ),
          actions: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isTimeRunningOut ? Colors.red.withValues(alpha: 0.1) : Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isTimeRunningOut ? Colors.red : Colors.blue, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 16, color: isTimeRunningOut ? Colors.red : Colors.blue[700]),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(_remainingTime),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isTimeRunningOut ? Colors.red : Colors.blue[800]),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.campaign.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Text(widget.campaign.description, style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5)),
                      const SizedBox(height: 30),

                      ...widget.sensors.map((sensor) {
                        final List<DataRecord> items = _collectedData[sensor.name] ?? [];
                        final int collectedCount = items.length;
                        final isCompleted = collectedCount >= sensor.maxReadings;
                        final isReady = _isSensorReady(sensor);

                        String timeConstraint = sensor.timeInterval > 0 ? "⏱ ${sensor.timeInterval}s  " : "";
                        String spaceConstraint = sensor.spaceInterval > 0 ? "📏 ${sensor.spaceInterval}m" : "";

                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: isCompleted ? Colors.green : Colors.grey.shade300, width: isCompleted ? 2 : 1),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(_getSensorIcon(sensor.name), size: 28, color: isCompleted ? Colors.green : Colors.blue[700]),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(sensor.name.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                          if (timeConstraint.isNotEmpty || spaceConstraint.isNotEmpty)
                                            Text("Vincoli: $timeConstraint$spaceConstraint", style: TextStyle(fontSize: 12, color: Colors.red[700])),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      "$collectedCount / ${sensor.maxReadings}",
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isCompleted ? Colors.green : Colors.grey[700]),
                                    ),
                                  ],
                                ),
                                if (sensor.instruction != null && sensor.instruction!.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Text(sensor.instruction!, style: TextStyle(color: Colors.grey[800], fontStyle: FontStyle.italic)),
                                ],
                                const SizedBox(height: 16),

                                ElevatedButton.icon(
                                  onPressed: (isCompleted || !isReady) ? null : () => _executeTask(sensor),
                                  icon: Icon(isCompleted ? Icons.check : (!isReady ? Icons.hourglass_bottom : Icons.add_circle_outline)),
                                  label: Text(isCompleted ? "Completato" : (!isReady ? "In attesa vincoli..." : "Raccogli Dato")),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(double.infinity, 45),
                                    backgroundColor: isCompleted ? Colors.green : Colors.blue[700],
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: Colors.grey[300],
                                    disabledForegroundColor: Colors.grey[600],
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),

                                if (items.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  const Divider(),
                                  const SizedBox(height: 8),
                                  const Text("Dati acquisiti:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
                                  const SizedBox(height: 8),
                                  ...items.map((item) {
                                    DateTime dt = DateTime.parse(item.timestamp);
                                    String ora = "${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}:${dt.second.toString().padLeft(2,'0')}";

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[50],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey.shade200),
                                      ),
                                      child: ListTile(
                                        dense: true,
                                        leading: Icon(Icons.insert_drive_file, color: Colors.blue[400]),
                                        title: Text(item.payload, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        subtitle: Text("Ore: $ora", style: const TextStyle(fontSize: 12)),
                                        onTap: () => _openPreview(item.payload),
                                        trailing: IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                                          onPressed: () => _deleteCollectedItem(item),
                                          tooltip: "Elimina dato",
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ]
                              ],
                            ),
                          ),
                        );
                      }).toList(),

                      if (widget.campaign.question != null && widget.campaign.question!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Card(
                          elevation: 0,
                          color: Colors.blue.withValues(alpha: 0.05),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.blue.shade200)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.help_outline, color: Colors.blue),
                                    SizedBox(width: 8),
                                    Text("Rispondi alla domanda", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(widget.campaign.question!, style: const TextStyle(fontSize: 16)),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _questionController,
                                  decoration: InputDecoration(
                                    hintText: "Scrivi qui la tua risposta...",
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  maxLines: 3,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
                ),
                child: SafeArea(
                  child: ElevatedButton(
                    onPressed: _submitData,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 55),
                      backgroundColor: Colors.blue[700],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text("INVIA DATI", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}