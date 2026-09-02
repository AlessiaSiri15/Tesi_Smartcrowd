import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:light/light.dart';
import 'package:dchs_motion_sensors/dchs_motion_sensors.dart';
import 'dart:convert';

/// [SensorService]
/// Servizio centralizzato per la gestione dell'hardware del dispositivo,
/// la richiesta dei permessi di sistema, l'acquisizione multimediale (foto, video, audio)
/// e la lettura dei sensori fisici per la raccolta dati nelle missioni.
class SensorService {

  // 1. GENERATORE DEL PERCORSO SICURO
  /// Genera un percorso di archiviazione locale sicuro all'interno della cartella dei documenti dell'app,
  /// associando un nome univoco basato su timestamp ed estensione.
  Future<String> getSecureFilePath(String extension) async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${directory.path}/data_$timestamp.$extension';
  }

  // 2. GESTIONE PERMESSI
  /// Verifica e richiede dinamicamente i permessi di accesso a fotocamera e microfono
  /// in base alla tipologia di sensore o attività richiesta.
  Future<bool> checkAndRequestPermissions(String sensorName, BuildContext context) async {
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

    // Mostra un feedback visivo in caso di permessi negati
    if (!isGranted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permesso negato!'), backgroundColor: Colors.red)
      );
    }
    return isGranted;
  }

  // 3. FOTOCAMERA
  /// Avvia la fotocamera nativa per catturare un'immagine fissa,
  /// comprimendola leggermente e salvandola in un percorso sicuro.
  Future<String?> capturePhoto() async {
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);

    if (photo != null) {
      final securePath = await getSecureFilePath('jpg');
      await photo.saveTo(securePath);
      return securePath;
    }
    return null;
  }

  // 4. VIDEOCAMERA
  /// Avvia la registrazione video tramite la fotocamera con un limite massimo di durata (30 secondi).
  Future<String?> captureVideo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(seconds: 30));

    if (video != null) {
      final securePath = await getSecureFilePath('mp4');
      await video.saveTo(securePath);
      return securePath;
    }
    return null;
  }

  // 5. REGISTRATORE AUDIO CON POPUP
  /// Apre una finestra di dialogo interattiva per gestire la registrazione audio in tempo reale.
  Future<String?> captureAudioDialog(BuildContext context) async {
    final audioRecorder = AudioRecorder();
    String securePath = await getSecureFilePath('m4a');
    bool isRecording = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Audio Recording'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isRecording ? Icons.mic : Icons.mic_none, size: 50, color: isRecording ? Colors.red : Colors.grey),
                const SizedBox(height: 16),
                Text(isRecording ? "Recording in progress..." : "Press to start"),
              ],
            ),
            actions: [
              if (!isRecording)
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('CANCEL')
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: isRecording ? Colors.red : Colors.blue),
                onPressed: () async {
                  if (isRecording) {
                    await audioRecorder.stop();
                    setStateDialog(() => isRecording = false);
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  } else {
                    await audioRecorder.start(const RecordConfig(), path: securePath);
                    setStateDialog(() => isRecording = true);
                  }
                },
                child: Text(isRecording ? 'STOP' : 'REC'),
              ),
            ],
          );
        },
      ),
    );

    // Verifica l'effettiva creazione del file registrato prima di restituire il percorso
    if (await File(securePath).exists()) {
      return securePath;
    }
    return null;
  }

  // =========================================================================
  // LETTURA DI UN SINGOLO VALORE PER SENSORE (FORMATO JSON)
  // =========================================================================
  /// Legge un singolo campione dai sensori hardware dello smartphone (accelerometro, giroscopio, luce, ecc.),
  /// strutturando il risultato in formato JSON compatibile con il backend.
  Future<String?> captureHardwareSensor(String sensorType, BuildContext context) async {

    // Mappa che conterrà i dati esatti richiesti dal backend
    Map<String, dynamic>? payload;
    final name = sensorType.toLowerCase().trim();

    try {
      // 1. ACCELEROMETRO
      if (name == 'accelerometer') {
        final event = await accelerometerEventStream().first;
        payload = { "x": event.x, "y": event.y, "z": event.z };
      }
      // 2. GIROSCOPIO
      else if (name == 'gyroscope') {
        final event = await gyroscopeEventStream().first;
        payload = { "x": event.x, "y": event.y, "z": event.z };
      }
      // 3. MAGNETOMETRO
      else if (name == 'magnetometer') {
        final event = await magnetometerEventStream().first;
        payload = { "x": event.x, "y": event.y, "z": event.z };
      }
      // 4. LUCE AMBIENTALE (Il backend si aspetta { lux: numero })
      else if (name == 'ambientlightsensor') {
        Light light = Light();
        final luxValue = await light.lightSensorStream.first;
        payload = { "lux": luxValue };
      }
      // 5. ACCELERAZIONE LINEARE
      else if (name == 'linearaccelerationsensor') {
        final event = await userAccelerometerEventStream().first;
        payload = { "x": event.x, "y": event.y, "z": event.z };
      }
      // 6. GRAVITÀ
      else if (name == 'gravitysensor') {
        final acc = await accelerometerEventStream().first;
        final userAcc = await userAccelerometerEventStream().first;
        payload = {
          "x": acc.x - userAcc.x,
          "y": acc.y - userAcc.y,
          "z": acc.z - userAcc.z
        };
      }
      // 7. & 8. ORIENTAMENTO (Il backend si aspetta { quaternion: [...] })
      else if (name == 'relativeorientationsensor' || name == 'absoluteorientationsensor') {

        if (name == 'absoluteorientationsensor') {
          final event = await motionSensors.absoluteOrientation.first;
          payload = {
            "quaternion": [event.yaw, event.pitch, event.roll]
          };
        } else {
          final event = await motionSensors.orientation.first;
          payload = {
            "quaternion": [event.yaw, event.pitch, event.roll]
          };
        }

      }

      // SALVATAGGIO DEL FILE (Ora come .json!)
      if (payload != null) {
        final securePath = await getSecureFilePath('json'); // <-- Salvataggio in formato json
        final file = File(securePath);

        // Trasforma la Mappa Dart in una stringa JSON perfetta e la salva su file
        await file.writeAsString(jsonEncode(payload));

        return securePath;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Sensore "$sensorType" non riconosciuto!'), backgroundColor: Colors.orange)
          );
        }
      }
    } catch (e) {
      debugPrint("Errore sensore: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
      }
    }

    return null;
  }
}