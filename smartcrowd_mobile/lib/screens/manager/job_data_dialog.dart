import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../services/api_service.dart';
import '../../services/download_service.dart';
import '../../services/media_service.dart';
import '../../widgets/media_dialog_helper.dart';

/// rappresenta un modale che mostra i dati dettagliati di un job completato da un worker,
/// incluse le informazioni generali, i sensori mancanti, le mappe di localizzazione delle letture e i pulsanti di download.
class JobDataDialog extends StatefulWidget {
  final Map<String, dynamic> job;
  final Map<String, dynamic> campaign;

  const JobDataDialog({super.key, required this.job, required this.campaign});

  @override
  State createState() => _JobDataDialogState();
}

class _JobDataDialogState extends State<JobDataDialog> {
  bool _isLoading = true;
  List<dynamic> _sensorData = [];
  List<dynamic> _missingSensors = [];

  @override
  void initState() {
    super.initState();
    _fetchSensorData();
  }
  /// Recupera dal backend i dati dei sensori registrati per questo specifico job e calcola eventuali sensori mancanti
  Future<void> _fetchSensorData() async {
    final jobId = widget.job['_id'] ?? widget.job['id'];
    final data = await ApiService.getSensorData(jobId);

    final campaignSensors = widget.campaign['sensors'] as List<dynamic>? ?? [];
    List<dynamic> missing = [];

    for (var cs in campaignSensors) {
      bool found = data.any((d) => d['name'] == cs['name']);
      if (!found) {
        missing.add(cs);
      }
    }

    if (!mounted) return;

    setState(() {
      _sensorData = data;
      _missingSensors = missing;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.job;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
          maxWidth: MediaQuery.of(context).size.width * 0.9,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Job Id: ${j['_id'] ?? j['id'] ?? ''}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text("Worker ID: ${j['workerIDMW'] ?? j['workerId'] ?? ''}", style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 4),
                Text("Status: ${j['status'] ?? ''}", style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 4),
                Text("Answer: ${j['answer'] ?? j['jobAnswer'] ?? 'None'}", style: const TextStyle(fontSize: 13)),

                if (_missingSensors.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    children: [
                      const Text("Missing: ", style: TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(
                        _missingSensors.map((m) => m['name']).join(', '),
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ],
                  ),
                ],

                if (j['status'] == "FAILED" && j['failReason'] != null) ...[
                  const SizedBox(height: 6),
                  Text("Fail reason: ${j['failReason']}", style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],

                const Divider(height: 24, thickness: 1),
                // Genera la lista delle card dei sensori o un messaggio se non ci sono dati
                if (_sensorData.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text("No sensor data recorded for this job.")))
                else
                  ..._sensorData.map((sensorItem) => _buildSensorCard(sensorItem)),
              ],
            ),
          ),
        ),
      ),
    );
  }
  /// Costruisce la card grafica per ciascun sensore registrato, mostrando mappa, letture e pulsante di download
  Widget _buildSensorCard(Map<String, dynamic> sensorItem) {
    final String name = sensorItem['name'] ?? 'Sensor';
    final List<dynamic> readings = sensorItem['data'] ?? [];

    final campaignSensors = widget.campaign['sensors'] as List<dynamic>? ?? [];

    final sensorReq = campaignSensors.firstWhere(
            (cs) => cs['name'] == name,
        orElse: () => <String, dynamic>{}
    );
    final int maxReadings = sensorReq['maxReadings'] ?? readings.length;

    List locations = [];
    for (var r in readings) {
      if (r['location'] != null && r['location']['lat'] != null && r['location']['lng'] != null) {
        locations.add(LatLng(r['location']['lat'].toDouble(), r['location']['lng'].toDouble()));
      }
    }

    final LatLng center = locations.isNotEmpty ? locations.first : const LatLng(44.8015, 10.3279);

    final bool isMediaSensor = ["Audio", "Video", "Photo"].contains(name) ||
        name.toLowerCase().contains('audio') ||
        name.toLowerCase().contains('video') ||
        name.toLowerCase().contains('photo') ||
        name.toLowerCase().contains('image');

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text("${readings.length} / $maxReadings", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey)),
            const SizedBox(height: 10),

            if (locations.isNotEmpty)
              SizedBox(
                height: 220,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: FlutterMap(
                    options: MapOptions(initialCenter: center, initialZoom: 18),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c'],
                        userAgentPackageName: 'com.example.smartcrowd_mobile',
                      ),
                      PolylineLayer(
                        polylines: [
                          Polyline(points: List.from(locations), strokeWidth: 4, color: Colors.blue),
                        ],
                      ),
                      MarkerLayer(
                        markers: locations.map((loc) => Marker(
                          point: loc,
                          width: 30,
                          height: 30,
                          child: const Icon(Icons.location_on, color: Colors.red, size: 26),
                        )).toList(),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 10),

            ...readings.map((r) {
              final payload = r['payload'];

              if (isMediaSensor) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ListTile(

                    title: Text(
                      "Show $name",
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      "Payload ID: $payload",
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () {
                      MediaDialogHelper.show(context, name, payload);
                    },
                  ),
                );
              }

              return Container(
                width: double.infinity,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black12))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Timestamp: ${r['timestamp'] ?? ''}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 4),
                    if (payload is Map)
                      ...payload.entries.map((entry) => Text("${entry.key}: ${entry.value}", style: const TextStyle(fontSize: 13)))
                    else
                      Text("Payload: $payload", style: const TextStyle(fontSize: 13)),
                  ],
                ),
              );
            }),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMediaSensor ? Colors.blue.shade700 : Colors.green.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (isMediaSensor && readings.isNotEmpty) {
                    final payload = readings.first['payload'];

                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Download di $name in corso...")),
                    );

                    final File? downloadedFile = await MediaService.downloadAndSaveMedia(
                      sensorName: name,
                      payloadId: payload,
                    );

                    if (!context.mounted) return;
                    if (downloadedFile != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("File salvato in: ${downloadedFile.path}")),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Errore durante il download del file.")),
                      );
                    }
                  } else {
                    await DownloadService.downloadSensorCsv(
                      sensorName: name,
                      readings: readings,
                    );
                  }
                },
                child: Text(
                  isMediaSensor ? "DOWNLOAD ${name.toUpperCase()}" : "DOWNLOAD DATA (CSV)",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

 /* void _showMediaDialog(BuildContext context, String sensorName, dynamic payload) {
    final String mediaUrl = MediaService.getMediaUrl(sensorName: sensorName, payloadId: payload);
    final String lowerName = sensorName.toLowerCase();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(sensorName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),

              if (lowerName.contains('photo') || lowerName.contains('image'))
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 350),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      mediaUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(child: CircularProgressIndicator());
                      },
                      errorBuilder: (context, error, stackTrace) => const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text(
                          "Impossibile caricare l'immagine dal server.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: SelectableText(
                    "URL del file multimediale:\n$mediaUrl",
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.blue),
                  ),
                ),

              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("CLOSE"),
              ),
            ],
          ),
        ),
      ),
    );
  }*/
}