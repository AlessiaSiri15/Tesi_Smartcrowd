import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../database/app_database.dart';
import '../database/entities/campaign.dart';
import '../database/entities/campaign_sensor.dart';
import 'package:geolocator/geolocator.dart';

class MissionDetailsScreen extends StatefulWidget {
  final AppDatabase database;

  const MissionDetailsScreen({Key? key, required this.database}) : super(key: key);

  @override
  State<MissionDetailsScreen> createState() => _MissionDetailsScreenState();
}

class _MissionDetailsScreenState extends State<MissionDetailsScreen> {
  Campaign? _campaign;
  List<CampaignSensor> _sensors = [];
  bool _isLoading = true;

  // Variabili per la mappa
  List<LatLng> _targetPoints = [];

  @override
  void initState() {
    super.initState();
    _loadMissionData();
  }

  Future<void> _loadMissionData() async {
    final activeJob = await widget.database.jobDao.findActiveJob();

    if (activeJob != null) {
      final campaign = await widget.database.campaignDao.findCampaignById(activeJob.campaignID);
      final sensors = await widget.database.campaignDao.findSensorsForCampaign(activeJob.campaignID);

      // Decodifichiamo il GeoJSON per la mappa!
      List<LatLng> extractedPoints = [];
      if (campaign != null && campaign.geojson != null) {
        try {
          final geoData = jsonDecode(campaign.geojson!);
          // Il nostro mock è un MultiPoint con array di coordinate [lng, lat]
          if (geoData['type'] == 'MultiPoint') {
            final List coordinates = geoData['coordinates'];
            for (var coord in coordinates) {
              // Attenzione: GeoJSON usa sempre [Longitudine, Latitudine]
              extractedPoints.add(LatLng(coord[1], coord[0]));
            }
          }
        } catch (e) {
          print("Errore nella lettura del GeoJSON: $e");
        }
      }

      setState(() {
        _campaign = campaign;
        _sensors = sensors;
        _targetPoints = extractedPoints;
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  IconData _getSensorIcon(String sensorName) {
    switch (sensorName.toLowerCase()) {
      case 'photo': return Icons.camera_alt;
      case 'audio': return Icons.mic;
      case 'gps': return Icons.location_on;
      case 'accelerometer': return Icons.speed;
      default: return Icons.sensors;
    }
  }


  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_campaign == null) {
      return const Scaffold(body: Center(child: Text("Errore: Nessuna missione trovata.")));
    }

    // Determiniamo se è una campagna su posizione
    final isPositional = _campaign!.campaignType == 'Pos';

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Dettagli Missione"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- MAPPA (Mostrata solo se ci sono coordinate) ---
                    if (isPositional && _targetPoints.isNotEmpty)
                      SizedBox(
                        height: 200,
                        width: double.infinity,
                        child: FlutterMap(
                          options: MapOptions(
                            // Centriamo la mappa sul primo punto
                            initialCenter: _targetPoints.first,
                            initialZoom: 16.0,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.smartcrowd.app',
                            ),
                            // Disegniamo i cerchi per indicare l'area valida (il buffer)
                            CircleLayer(
                              circles: _targetPoints.map((point) => CircleMarker(
                                point: point,
                                color: Colors.blue.withValues(alpha: 0.3),
                                borderColor: Colors.blue,
                                borderStrokeWidth: 2,
                                radius: _campaign!.buffer?.toDouble() ?? 20.0,                                useRadiusInMeter: true,
                              )).toList(),
                            ),
                            // Mettiamo un pin rosso esatto sui punti
                            MarkerLayer(
                              markers: _targetPoints.map((point) => Marker(
                                point: point,
                                width: 40,
                                height: 40,
                                // 5. "builder: (ctx) =>" è stato sostituito direttamente da "child:"
                                child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                              )).toList(),
                            ),
                          ],
                        ),
                      ),

                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- BADGE TIPO CAMPAGNA ---
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isPositional ? Colors.orange[100] : Colors.green[100],
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isPositional ? "📍 Basata su Posizione" : "🌍 Campagna Globale",
                              style: TextStyle(
                                color: isPositional ? Colors.orange[900] : Colors.green[900],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // --- TITOLO E DESCRIZIONE ---
                          Text(
                            _campaign!.title,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _campaign!.description,
                            style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5),
                          ),
                          const SizedBox(height: 30),

                          // --- SENSORI RICHIESTI ---
                          const Text(
                            "Cosa dovrai raccogliere:",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),

                          ..._sensors.map((sensor) {
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blue.withOpacity(0.1),
                                  child: Icon(_getSensorIcon(sensor.name), color: Colors.blue),
                                ),
                                title: Text(sensor.name),
                                subtitle: Text(sensor.instruction ?? "Nessuna istruzione"),
                                trailing: Text("${sensor.maxReadings}x", style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // --- BOTTONE START MISSIONE ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
              ),
              child: SafeArea(
                child: ElevatedButton(
                  onPressed: () {
                    print("Inizio fase di raccolta dati!");
                    // TODO: Passaggio alla schermata dei Task
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    "Inizia Missione",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}