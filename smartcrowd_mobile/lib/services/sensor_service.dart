import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:light/light.dart';
import 'package:motion_sensors/motion_sensors.dart';

class SensorService {

  // 1. GENERATORE DEL PERCORSO SICURO
  Future<String> getSecureFilePath(String extension) async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${directory.path}/data_$timestamp.$extension';
  }

  // 2. GESTIONE PERMESSI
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

    if (!isGranted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permesso negato!'), backgroundColor: Colors.red)
      );
    }
    return isGranted;
  }

  // 3. FOTOCAMERA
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
            title: const Text('Registrazione Audio'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isRecording ? Icons.mic : Icons.mic_none, size: 50, color: isRecording ? Colors.red : Colors.grey),
                const SizedBox(height: 16),
                Text(isRecording ? "Registrazione in corso..." : "Premi per iniziare"),
              ],
            ),
            actions: [
              if (!isRecording)
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('ANNULLA')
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

    if (await File(securePath).exists()) {
      return securePath;
    }
    return null;
  }

  // =========================================================================
  // LETTURA DI UN SINGOLO VALORE PER QUALSIASI SENSORE INERZIALE/AMBIENTALE
  // =========================================================================
  Future<String?> captureHardwareSensor(String sensorType, BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lettura sensore in corso...'))
    );

    List<String> dataLines = [];
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    // Convertiamo in minuscolo per non avere problemi con maiuscole/minuscole dal server
    final name = sensorType.toLowerCase().trim();

    try {
      // 1. ACCELEROMETRO
      if (name == 'accelerometer') {
        final event = await accelerometerEventStream().first;
        dataLines = ["timestamp,x,y,z", "$timestamp,${event.x},${event.y},${event.z}"];
      }
      // 2. GIROSCOPIO
      else if (name == 'gyroscope') {
        final event = await gyroscopeEventStream().first;
        dataLines = ["timestamp,x,y,z", "$timestamp,${event.x},${event.y},${event.z}"];
      }
      // 3. MAGNETOMETRO
      else if (name == 'magnetometer') {
        final event = await magnetometerEventStream().first;
        dataLines = ["timestamp,x,y,z", "$timestamp,${event.x},${event.y},${event.z}"];
      }
      // 4. LUCE AMBIENTALE
      else if (name == 'ambientlightsensor') {
        Light light = Light();
        final luxValue = await light.lightSensorStream.first;
        dataLines = ["timestamp,lux", "$timestamp,$luxValue"];
      }
      // 5. ACCELERAZIONE LINEARE (accelerometro SENZA la gravità)
      else if (name == 'linearaccelerationsensor') {
        // Su Flutter si chiama "UserAccelerometer"
        final event = await userAccelerometerEventStream().first;
        dataLines = ["timestamp,x,y,z", "$timestamp,${event.x},${event.y},${event.z}"];
      }
      // 6. GRAVITÀ (Accelerazione totale - Accelerazione lineare)
      else if (name == 'gravitysensor') {
        final acc = await accelerometerEventStream().first;
        final userAcc = await userAccelerometerEventStream().first;

        final gravityX = acc.x - userAcc.x;
        final gravityY = acc.y - userAcc.y;
        final gravityZ = acc.z - userAcc.z;

        dataLines = ["timestamp,x,y,z", "$timestamp,$gravityX,$gravityY,$gravityZ"];
      }
      // 7. ORIENTAMENTO RELATIVO (Beccheggio, Rollio, Imbardata)
      else if (name == 'relativeorientationsensor') {
        final event = await motionSensors.orientation.first;
        dataLines = ["timestamp,yaw,pitch,roll", "$timestamp,${event.yaw},${event.pitch},${event.roll}"];
      }
      // 8. ORIENTAMENTO ASSOLUTO (Rispetto al Nord Magnetico)
      else if (name == 'absoluteorientationsensor') {
        final event = await motionSensors.absoluteOrientation.first;
        dataLines = ["timestamp,yaw,pitch,roll", "$timestamp,${event.yaw},${event.pitch},${event.roll}"];
      }

      // SALVATAGGIO DEL FILE CSV (Se il sensore è stato riconosciuto)
      if (dataLines.isNotEmpty) {
        final securePath = await getSecureFilePath('csv');
        final file = File(securePath);
        await file.writeAsString(dataLines.join('\n'));
        return securePath;
      } else {
        // SE IL SERVER INVIA UN NOME STRANO CHE NON È NELLA LISTA!
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('Sensore "$sensorType" non riconosciuto dall\'app!'),
                  backgroundColor: Colors.orange
              )
          );
        }
      }
    } catch (e) {
      debugPrint("Errore durante la lettura del sensore fisico: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Errore sensore: $e'), backgroundColor: Colors.red)
        );
      }
    }

    return null; // Ritorna null in caso di fallimento o nome errato
  }
}