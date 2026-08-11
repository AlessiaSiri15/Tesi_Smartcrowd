import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../database/app_database.dart';
import '../database/entities/campaign.dart';
import '../database/entities/campaign_sensor.dart';
import 'task_screen.dart';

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

  List<LatLng> _targetPoints = [];
  LatLng? _userLocation;
  bool _hasLocationPermission = false;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  Future<void> _initScreen() async {
    await _loadMissionData();
    // Non blocchiamo il caricamento della pagina per colpa del GPS
    _requestLocationImmediately();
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

          if (geoData['type'] == 'MultiPoint') {
            final List coordinates = geoData['coordinates'];
            for (var coord in coordinates) {
              extractedPoints.add(LatLng(coord[1], coord[0]));
            }
          } else if (geoData['type'] == 'Polygon') {
            final List rings = geoData['coordinates'];
            if (rings.isNotEmpty) {
              final List exteriorRing = rings[0];
              for (var coord in exteriorRing) {
                extractedPoints.add(LatLng(coord[1], coord[0]));
              }
            }
          }
        } catch (e) {
          debugPrint("Errore parsing GeoJSON: $e");
        }
      }

      setState(() {
        _campaign = campaign;
        _sensors = sensors;
        _targetPoints = extractedPoints;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestLocationImmediately() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      if (mounted) {
        setState(() => _hasLocationPermission = true);
      }

      try {
        // Lettura rapida dalla memoria
        Position? lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && mounted) {
          setState(() {
            _userLocation = LatLng(lastKnown.latitude, lastKnown.longitude);
          });
        }

        // Lettura satellitare con tolleranza (se fallisce, tiene la lastKnown)
        Position currentPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 5),
        );

        if (mounted) {
          setState(() {
            _userLocation = LatLng(currentPosition.latitude, currentPosition.longitude);
          });
        }
      } catch (e) {
        debugPrint("Timeout GPS: Impossibile ottenere la posizione esatta al momento.");
      }
    }
  }

  // --- ALGORITMO GEOFENCING (Ray Casting) ---
  bool _isPointInsidePolygon(LatLng point, List<LatLng> polygon) {
    if (polygon.isEmpty) return false;

    int intersectCount = 0;
    for (int i = 0; i < polygon.length; i++) {
      LatLng vertA = polygon[i];
      LatLng vertB = polygon[(i + 1) % polygon.length];

      if (_rayCastIntersect(point, vertA, vertB)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2) == 1;
  }

  bool _rayCastIntersect(LatLng point, LatLng vertA, LatLng vertB) {
    double px = point.longitude, py = point.latitude;
    double ax = vertA.longitude, ay = vertA.latitude;
    double bx = vertB.longitude, by = vertB.latitude;

    if (py == ay || py == by) py += 0.00000001;
    if (py < ay && py < by) return false;
    if (py > ay && py > by) return false;
    if (px > ax && px > bx) return false;
    if (px < ax && px < bx) return true;

    double intersectX = ax + ((py - ay) / (by - ay)) * (bx - ax);
    return px <= intersectX;
  }

  IconData _getSensorIcon(String sensorName) {
    switch (sensorName.toLowerCase()) {
      case 'photo': return Icons.camera_alt;
      case 'audio': return Icons.mic;
      case 'video': return Icons.videocam;
      default: return Icons.sensors;
    }
  }

  Widget _buildMapSection() {
    return SizedBox(
      height: 250,
      width: double.infinity,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _targetPoints.isNotEmpty ? _targetPoints.first : const LatLng(0,0),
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
          Positioned(
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Ora il mirino appare SEMPRE. Se non ha la posizione, cliccandolo riprova a cercarla!
                FloatingActionButton.small(
                  heroTag: "btnLocateMe",
                  backgroundColor: Colors.white,
                  child: Icon(
                    _userLocation != null ? Icons.my_location : Icons.location_searching,
                    color: _userLocation != null ? Colors.blue[700] : Colors.red,
                  ),
                  onPressed: () {
                    if (_userLocation != null) {
                      _mapController.move(_userLocation!, 16.0);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cerco la tua posizione...')));
                      _requestLocationImmediately(); // Riprova a forzare il GPS
                    }
                  },
                ),
                const SizedBox(height: 16),
                FloatingActionButton.small(
                  heroTag: "btnZoomIn",
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.add, color: Colors.black),
                  onPressed: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1),
                ),
                FloatingActionButton.small(
                  heroTag: "btnZoomOut",
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.remove, color: Colors.black),
                  onPressed: () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_campaign == null) return const Scaffold(body: Center(child: Text("Errore: Nessuna missione trovata.")));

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
                    if (isPositional && _targetPoints.isNotEmpty) _buildMapSection(),
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          Text(_campaign!.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text(_campaign!.description, style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5)),
                          const SizedBox(height: 30),
                          const Text("Cosa dovrai raccogliere:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),

                          // --- QUI HO RIPRISTINATO I VINCOLI DI TEMPO E SPAZIO ---
                          ..._sensors.map((sensor) {
                            String timeConstraint = sensor.timeInterval > 0 ? "⏱ Ogni ${sensor.timeInterval} s  " : "";
                            String spaceConstraint = sensor.spaceInterval > 0 ? "📏 Ogni ${sensor.spaceInterval} m" : "";

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blue.withValues(alpha: 0.1),
                                  child: Icon(_getSensorIcon(sensor.name), color: Colors.blue),
                                ),
                                title: Text(sensor.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(sensor.instruction ?? "Nessuna istruzione"),
                                    if (timeConstraint.isNotEmpty || spaceConstraint.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text(
                                          "$timeConstraint$spaceConstraint",
                                          style: TextStyle(
                                              color: Colors.red[700],
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13
                                          ),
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

            // --- BOTTONE DI START ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
              ),
              child: SafeArea(
                child: ElevatedButton(
                  onPressed: () {
                    if (isPositional && !_hasLocationPermission) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permessi GPS necessari.')));
                      return;
                    }

                    if (isPositional) {
                      if (_userLocation == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('GPS non trovato, usa il mirino rosso sulla mappa per forzare la ricerca.')));
                        return;
                      }

                      bool isInside = _isPointInsidePolygon(_userLocation!, _targetPoints);
                      if (!isInside) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Avvicinati! Sei fuori dall\'area.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                    }

                    // Se passa i controlli, va alla task screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TaskScreen(
                          database: widget.database,
                          campaign: _campaign!,
                          sensors: _sensors,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    backgroundColor: Colors.blue[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("Inizia Missione", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}