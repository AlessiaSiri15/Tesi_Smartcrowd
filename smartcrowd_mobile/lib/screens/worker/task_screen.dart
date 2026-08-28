import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../services/offline_cache_service.dart';
import '../../widgets/media_preview_dialogs.dart';
import '../../services/sensor_service.dart';
import '../../services/api_service.dart';
import '../welcome_screen.dart';

class TaskScreen extends StatefulWidget {
  final String campaignId;
  final String workerId;
  final String slotId;
  final String jobId;
  final Map<String, dynamic> campaignData;
  final List<dynamic> sensors;

  const TaskScreen({
    Key? key,
    required this.campaignId,
    required this.workerId,
    required this.slotId,
    required this.jobId,
    required this.campaignData,
    required this.sensors,
  }) : super(key: key);

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final SensorService _sensorService = SensorService();

  // Per i dati raccolti localmente prima dell'invio finale
  Map<String, List<Map<String, dynamic>>> _collectedData = {};

  final TextEditingController _questionController = TextEditingController();
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStream;

  Timer? _timer;
  Duration _remainingTime = const Duration(minutes: 30);

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initCollectedDataStructure();
    _initNotifications();
    _initMissionTimer();
    _startLocationStream();
  }

  void _initCollectedDataStructure() {
    for (var sensor in widget.sensors) {
      final name = sensor['name'] ?? 'sensor';
      // Recuperiamo i dati salvati in precedenza nella cache locale di Hive per questo job e sensore
      List<dynamic> localItems = OfflineCacheService.getLocalReadings("${widget.jobId}_$name");

      _collectedData[name] = localItems.map((e) => Map<String, dynamic>.from(e)).toList();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionStream?.cancel();
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _initNotifications() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);

    await _flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();
  }

  Future<void> _scheduleTimeoutNotification(Duration totalRemainingTime) async {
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
      } catch (e) {
        debugPrint("Errore notifiche: $e");
      }
    }
  }

  Future<void> _cancelNotification() async {
    await _flutterLocalNotificationsPlugin.cancel(id: 0);
  }

  void _initMissionTimer() {
    // 1. Puliamo sempre eventuali timer precedenti rimasti attivi
    _timer?.cancel();

    // 2. Leggiamo il tempo dal JSON della campagna corrente
    var timeRaw = widget.campaignData['timeToComplete'];
    String timeStr = timeRaw != null ? timeRaw.toString() : '30';

    if (timeStr.contains(':')) {
      List<String> parts = timeStr.split(':');
      if (parts.length == 3) {
        _remainingTime = Duration(
          hours: int.tryParse(parts[0]) ?? 0,
          minutes: int.tryParse(parts[1]) ?? 0,
          seconds: int.tryParse(parts[2]) ?? 0,
        );
      } else if (parts.length == 2) {
        _remainingTime = Duration(
          minutes: int.tryParse(parts[0]) ?? 0,
          seconds: int.tryParse(parts[1]) ?? 0,
        );
      }
    } else {
      // Se è un numero puro (es. in minuti oppure in millisecondi come salvato dal backend)
      int? parsedValue = int.tryParse(timeStr);
      if (parsedValue != null) {
        // Se il valore è molto grande (es. millisecondi tipo 7.2e6 del database), convertiamolo in minuti
        if (parsedValue > 86400) {
          _remainingTime = Duration(milliseconds: parsedValue);
        } else {
          _remainingTime = Duration(minutes: parsedValue);
        }
      } else {
        _remainingTime = const Duration(minutes: 30);
      }
    }

    // Se per qualche motivo il tempo calcolato è zero o negativo, mettiamo un default di sicurezza
    if (_remainingTime.inSeconds <= 0) {
      _remainingTime = const Duration(minutes: 30);
    }

    _scheduleTimeoutNotification(_remainingTime);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        if (mounted) {
          setState(() => _remainingTime -= const Duration(seconds: 1));
        }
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

  bool _isSensorReady(Map<String, dynamic> sensor) {
    final name = sensor['name'] ?? '';
    final timeInterval = sensor['timeInterval'] ?? 0;
    final spaceInterval = sensor['spaceInterval'] ?? 0;

    List<Map<String, dynamic>> items = _collectedData[name] ?? [];
    if (items.isEmpty) return true;

    Map<String, dynamic> lastItem = items.last;
    DateTime lastTime = DateTime.parse(lastItem['timestamp']);

    if (timeInterval > 0) {
      int elapsedSeconds = DateTime.now().difference(lastTime).inSeconds;
      if (elapsedSeconds < timeInterval) return false;
    }

    if (_currentPosition != null && spaceInterval > 0 && lastItem['lat'] != null && lastItem['lng'] != null) {
      double distance = Geolocator.distanceBetween(
        lastItem['lat'], lastItem['lng'],
        _currentPosition!.latitude, _currentPosition!.longitude,
      );
      if (distance < spaceInterval) return false;
    }

    return true;
  }

  Future<void> _executeTask(Map<String, dynamic> sensor) async {
    String name = sensor['name'] ?? '';
    bool hasPermission = await _sensorService.checkAndRequestPermissions(name, context);
    if (!hasPermission) return;

    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ricerca posizione GPS in corso...')));
      return;
    }

    String? savedFilePath;
    String sensorType = name.toLowerCase();

    try {
      if (sensorType.contains('photo')) {
        savedFilePath = await _sensorService.capturePhoto();
      } else if (sensorType.contains('video')) {
        savedFilePath = await _sensorService.captureVideo();
      } else if (sensorType.contains('audio')) {
        savedFilePath = await _sensorService.captureAudioDialog(context);
      } else {
        savedFilePath = await _sensorService.captureHardwareSensor(sensorType, context);
      }

      if (savedFilePath != null) {
        final newRecord = {
          'sensorName': name,
          'timestamp': DateTime.now().toIso8601String(),
          'lat': _currentPosition!.latitude,
          'lng': _currentPosition!.longitude,
          'payload': savedFilePath,
        };
        // --- SALVATAGGIO TEMPORANEO IN LOCALE (CACHE) ---
        await OfflineCacheService.saveReadingLocally("${widget.jobId}_$name", newRecord);
        // ------------------------------------------------
        setState(() {
          _collectedData[name]?.add(newRecord);
        });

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

  Future<void> _deleteCollectedItem(String sensorName, Map<String, dynamic> record) async {
    try {
      final file = File(record['payload']);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint("Errore eliminazione file fisico: $e");
    }

    setState(() {
      _collectedData[sensorName]?.remove(record);
    });
  }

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
      await _cancelNotification();
      Navigator.of(context).pop();
    }
  }

  void _showTimeoutDialog() {
    // --- PULIZIA CACHE LOCALE (Tempo scaduto, missione fallita/annullata) ---
    for (var sensor in widget.sensors) {
      final name = sensor['name'] ?? 'sensor';
      OfflineCacheService.clearLocalReadings("${widget.jobId}_$name");
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Tempo Scaduto!'),
        content: const Text('Il tempo limite per questa missione è terminato. Il lavoro sarà annullato.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          ElevatedButton(
            onPressed: () {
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

  Future<void> _submitData() async {
    int totalCollected = _collectedData.values.fold(0, (sum, list) => sum + list.length);
    final question = widget.campaignData['question'];

    if (totalCollected == 0 && (question == null || _questionController.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nessun dato raccolto da inviare!'))
      );
      return;
    }

    bool? confirmSubmit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Inviare i dati?'),
        content: Text('Hai completato $totalCollected task.\nVuoi concludere e inviare la missione al server?'),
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

    if (confirmSubmit != true) return;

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
      // Invio tramite ApiService
      await ApiService.submitMission(
        jobId: widget.jobId,
        collectedData: _collectedData,
        answer: _questionController.text,
      );
      // --- PULIZIA CACHE LOCALE (Sincronizzazione completata) ---
      for (var sensor in widget.sensors) {
        final name = sensor['name'] ?? 'sensor';
        await OfflineCacheService.clearLocalReadings("${widget.jobId}_$name");
      }
      // ---------------------------------------------------------
      if (!mounted) return;
      Navigator.of(context).pop(); // Chiude il caricamento

      await _cancelNotification();

      /*ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Missione completata con successo! 🚀'), backgroundColor: Colors.green)
      );*/

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
            (Route<dynamic> route) => false,
      );
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Chiude sempre il caricamento

        // Controlliamo se l'errore riguarda solo la risposta testuale
        // ma i sensori sono già passati
        if (e.toString().contains('404') || e.toString().contains('postJobAnswer')) {
          // Consideriamo comunque completata la missione perché i sensori sono arrivati
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Missione completata (con avviso sul questionario)! 🚀'),
              backgroundColor: Colors.orange,
            ),
          );

          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                (Route<dynamic> route) => false,
          );
        } else {
          // Errore reale critico
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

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
    final title = widget.campaignData['title'] ?? 'Missione';
    final description = widget.campaignData['description'] ?? '';
    final question = widget.campaignData['question'];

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
              if (!_isWorkerInBounds())
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red, width: 1.5),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning, color: Colors.red),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "ATTENZIONE: Sei fuori dall'area consentita della campagna (Out of Bound)! Rientra nell'area per raccogliere i dati.",
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5)),
                      const SizedBox(height: 30),

                      ...widget.sensors.map((sensor) {
                        final name = sensor['name'] ?? 'sensore';
                        final instruction = sensor['instruction'] ?? 'Nessuna istruzione';
                        final timeInterval = sensor['timeInterval'] ?? 0;
                        final spaceInterval = sensor['spaceInterval'] ?? 0;
                        final maxReadings = sensor['maxReadings'] ?? 1;

                        final List<Map<String, dynamic>> items = _collectedData[name] ?? [];
                        final int collectedCount = items.length;
                        final isCompleted = collectedCount >= maxReadings;
                        final isReady = _isSensorReady(sensor);

                        String timeConstraint = timeInterval > 0 ? "⏱ ${timeInterval}s  " : "";
                        String spaceConstraint = spaceInterval > 0 ? "📏 ${spaceInterval}m" : "";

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
                                    Icon(_getSensorIcon(name), size: 28, color: isCompleted ? Colors.green : Colors.blue[700]),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(name.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                          if (timeConstraint.isNotEmpty || spaceConstraint.isNotEmpty)
                                            Text("Vincoli: $timeConstraint$spaceConstraint", style: TextStyle(fontSize: 12, color: Colors.red[700])),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      "$collectedCount / $maxReadings",
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isCompleted ? Colors.green : Colors.grey[700]),
                                    ),
                                  ],
                                ),
                                if (instruction.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Text(instruction, style: TextStyle(color: Colors.grey[800], fontStyle: FontStyle.italic)),
                                ],
                                const SizedBox(height: 16),

                                ElevatedButton.icon(
                                  // Se è completato, non è pronto, OPPURE È FUORI ZONA, disabilitiamo il bottone!
                                  onPressed: (isCompleted || !isReady || !_isWorkerInBounds()) ? null : () => _executeTask(sensor),
                                  icon: Icon(
                                    isCompleted
                                        ? Icons.check
                                        : (!isReady
                                        ? Icons.hourglass_bottom
                                        : (!_isWorkerInBounds() ? Icons.location_off : Icons.add_circle_outline)),
                                  ),
                                  label: Text(
                                      isCompleted
                                          ? "Completato"
                                          : (!isReady
                                          ? "In attesa vincoli..."
                                          : (!_isWorkerInBounds() ? "Fuori Zona (Out of Bound)" : "Raccogli Dato"))
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(double.infinity, 45),
                                    // Se è fuori zona diventa grigio, se è completato verde, altrimenti blu
                                    backgroundColor: !_isWorkerInBounds() ? Colors.grey : (isCompleted ? Colors.green : Colors.blue[700]),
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
                                    DateTime dt = DateTime.parse(item['timestamp']);
                                    String ora = "${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}:${dt.second.toString().padLeft(2,'0')}";
                                    String payloadPath = item['payload'] ?? '';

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
                                        title: Text(payloadPath.split('/').last, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        subtitle: Text("Ore: $ora", style: const TextStyle(fontSize: 12)),
                                        onTap: () => _openPreview(payloadPath),
                                        trailing: IconButton(
                                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                                          onPressed: () => _deleteCollectedItem(name, item),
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

                      if (question != null && question.isNotEmpty) ...[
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
                                Text(question, style: const TextStyle(fontSize: 16)),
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
  // Metodo per verificare se il worker è dentro l'area consentita (Poligono + Buffer)
  bool _isWorkerInBounds() {
    // Se non abbiamo ancora agganciato il GPS, per sicurezza blocchiamo o lasciamo passare temporaneamente
    if (_currentPosition == null) return true;

    // Leggiamo il buffer dal JSON della campagna (di default 0 metri se non specificato)
    var bufferRaw = widget.campaignData['buffer'];
    double bufferMeters = bufferRaw != null ? double.tryParse(bufferRaw.toString()) ?? 0.0 : 0.0;

    // Recuperiamo le coordinate del GeoJSON salvate nella campagna
    var geojson = widget.campaignData['geojson'];
    if (geojson == null || geojson['coordinates'] == null) {
      return true; // Se non ci sono restrizioni geografiche definite, passa liberamente
    }

    List<dynamic> coordinates = geojson['coordinates'];
    if (coordinates.isEmpty) return true;

    // Controlliamo se la posizione attuale è vicina ad almeno uno dei punti del MultiPoint + il buffer
    for (var point in coordinates) {
      if (point is List && point.length >= 2) {
        double targetLng = double.tryParse(point[0].toString()) ?? 0.0;
        double targetLat = double.tryParse(point[1].toString()) ?? 0.0;

        // Calcoliamo la distanza in metri tra la posizione attuale e il punto della campagna
        double distanceInMeters = Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          targetLat,
          targetLng,
        );

        // Se la distanza è inferiore o uguale alla tolleranza (distanza standard di geofencing + buffer), siamo dentro!
        // (Di solito un punto base ha una tolleranza nativa minima di 20-50m + il buffer inserito)
        double allowedDistance = 50.0 + bufferMeters;

        if (distanceInMeters <= allowedDistance) {
          return true; // Trovato almeno un punto valido, il worker è nell'area!
        }
      }
    }

    return false; // Nessun punto rientra nel raggio: OUT OF BOUND!
  }
}