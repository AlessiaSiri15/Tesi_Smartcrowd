import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../database/app_database.dart';
import '../database/entities/campaign.dart';
import '../database/entities/campaign_sensor.dart';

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
  LatLng? _userLocation;
  bool _hasLocationPermission = false;

  @override
  void initState() {
    super.initState();
    _loadMissionData();
    _requestLocationImmediately(); // Chiediamo subito i permessi!
  }

  // --- NUOVA LOGICA DEI PERMESSI IMMEDIATI ---
  Future<void> _requestLocationImmediately() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print("GPS spento.");
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      // Chiediamo i permessi esplicitamente
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      setState(() {
        _hasLocationPermission = true;
      });
      // Otteniamo la posizione per disegnarla subito sulla mappa
      Position currentPosition = await Geolocator.getCurrentPosition();
      setState(() {
        _userLocation = LatLng(currentPosition.latitude, currentPosition.longitude);
      });
    } else {
      print("Permessi negati dall'utente.");
    }
  }

  Future<void> _loadMissionData() async {
    final activeJob = await widget.database.jobDao.findActiveJob();

    if (activeJob != null) {
      final campaign = await widget.database.campaignDao.findCampaignById(activeJob.campaignID);
      final sensors = await widget.database.campaignDao.findSensorsForCampaign(activeJob.campaignID);

      List<LatLng> extractedPoints = [];
      if (campaign != null && campaign.geojson != null) {
        try {
          final geoData = jsonDecode(campaign.geojson!);
          if (geoData['type'] == 'MultiPoint' || geoData['type'] == 'Polygon') {
            final List coordinates = geoData['coordinates'];
            for (var coord in coordinates) {
              extractedPoints.add(LatLng(coord[1], coord[0]));
            }
          }
        } catch (e) {
          print("Errore GeoJSON: $e");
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

    final isPositional = _campaign!.campaignType == 'Pos';

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Dettagli Missione"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- MAPPA CON POLIGONO E UTENTE ---
                    if (isPositional && _targetPoints.isNotEmpty)
                      SizedBox(
                        height: 200,
                        width: double.infinity,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: _targetPoints.first,
                            initialZoom: 15.0,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.smartcrowd.app',
                            ),
                            PolygonLayer(
                              polygons: [
                                Polygon(
                                  points: _targetPoints,
                                  color: Colors.blue.withValues(alpha: 0.3),
                                  borderColor: Colors.blue,
                                  borderStrokeWidth: 3,
                                ),
                              ],
                            ),
                            if (_userLocation != null)
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _userLocation!,
                                    width: 40,
                                    height: 40,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        const Icon(Icons.circle, color: Colors.white, size: 24),
                                        Icon(Icons.circle, color: Colors.blue[700], size: 18),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),

                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),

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

                          const Text(
                            "Cosa dovrai raccogliere:",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),

                          ..._sensors.map((sensor) {
                            String timeConstraint = sensor.timeInterval > 0 ? "⏱ Ogni ${sensor.timeInterval} s  " : "";
                            String spaceConstraint = sensor.spaceInterval > 0 ? "📏 Ogni ${sensor.spaceInterval} m" : "";

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blue.withValues(alpha: 0.1),
                                  child: Icon(_getSensorIcon(sensor.name), color: Colors.blue),
                                ),
                                title: Text(sensor.name),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(sensor.instruction ?? "Nessuna istruzione"),
                                    if (timeConstraint.isNotEmpty || spaceConstraint.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6.0),
                                        child: Text(
                                          "$timeConstraint$spaceConstraint",
                                          style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.w600, fontSize: 13),
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: Text("${sensor.maxReadings}x", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
                    // SE E' POSIZIONALE MA NON HA I PERMESSI, LO BLOCCIAMO QUI
                    if (isPositional && !_hasLocationPermission) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Devi concedere i permessi GPS per questa missione.')),
                      );
                      return;
                    }

                    if (isPositional) {
                      // TODO: Algoritmo Ray Casting per verificare se _userLocation è dentro _targetPoints
                      print("Controllo Geofencing prima di avviare...");
                    }

                    print("Inizio fase di raccolta dati!");
                    // TODO: Navigazione verso la schermata dei Task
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