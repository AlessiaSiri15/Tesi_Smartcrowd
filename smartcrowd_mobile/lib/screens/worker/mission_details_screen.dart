import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../utils/geo_utils.dart';
import 'task_screen.dart';

/// mostra i dettagli di una specifica missione assegnata al worker,
/// incluse le informazioni generali, i sensori richiesti, l'area geografica su mappa e i controlli GPS obbligatori.
class MissionDetailsScreen extends StatefulWidget {
  final String campaignId;
  final String workerId;
  final String slotId;
  final String jobId;

  const MissionDetailsScreen({
    Key? key,
    required this.campaignId,
    required this.workerId,
    required this.slotId,
    required this.jobId,
  }) : super(key: key);

  @override
  State createState() => _MissionDetailsScreenState();
}

class _MissionDetailsScreenState extends State<MissionDetailsScreen> {
  Map<String, dynamic>? _campaignData;
  Map<String, dynamic>? _jobData;
  List<dynamic> _sensors = [];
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
  /// Avvia l'inizializzazione della schermata caricando i dati dal server e richiedendo la posizione GPS
  Future<void> _initScreen() async {
    await _loadMissionDataFromBackend();
    _requestLocationImmediately();
  }
  /// Esegue una richiesta HTTP al backend per prelevare i dati della campagna e del job associato
  Future<void> _loadMissionDataFromBackend() async {
    try {
      final url = Uri.parse(
          '${ApiService.baseUrl}/worker/campaign/getCampaignForJob?campaignId=${widget.campaignId}&slotId=${widget.slotId}&workerId=${widget.workerId}&jobId=${widget.jobId}'
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final campaign = data['campaign'];
        List<dynamic> sensorsList = campaign != null ? (campaign['sensors'] ?? []) : [];

        setState(() {
          _campaignData = campaign;
          _jobData = data;
          _sensors = sensorsList;
          _isLoading = false;
        });

        _parseGeoJson();
      } else {
        debugPrint("Errore dal server: ${response.statusCode} - ${response.body}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Errore di rete durante il carico della missione: $e");
      setState(() => _isLoading = false);
    }
  }

  // Estrazione GeoJSON sicura e tipizzata
  void _parseGeoJson() {
    if (_campaignData != null && _campaignData!['geojson'] != null) {
      try {
        final dynamic rawGeo = _campaignData!['geojson'];
        final Map<String, dynamic> geoData = rawGeo is String ? jsonDecode(rawGeo) : rawGeo;

        List<LatLng> extractedPoints = [];

        if (geoData['type'] == 'MultiPoint') {
          final List coordinates = geoData['coordinates'];
          for (var coord in coordinates) {
            extractedPoints.add(LatLng((coord[1] as num).toDouble(), (coord[0] as num).toDouble()));
          }
        } else if (geoData['type'] == 'Polygon') {
          final List rings = geoData['coordinates'];
          if (rings.isNotEmpty) {
            final List exteriorRing = rings[0];
            for (var coord in exteriorRing) {
              extractedPoints.add(LatLng((coord[1] as num).toDouble(), (coord[0] as num).toDouble()));
            }
          }
        }

        setState(() {
          // Forziamo esplicitamente il cast a List<LatLng> per evitare qualsiasi errore del compilatore
          _targetPoints = extractedPoints.cast<LatLng>();
        });
      } catch (e) {
        debugPrint("Errore parsing GeoJSON: $e");
      }
    }
  }
  /// Verifica obbligatoria del GPS attivo e dei permessi di localizzazione, mostrando un dialog bloccante se spento
  Future<void> _requestLocationImmediately() async {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      // Se il GPS è spento, mostriamo un dialog bloccante finché l'utente non lo attiva
      while (!serviceEnabled && mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text(' GPS Required'),
            content: const Text('Location services (GPS) are turned off. You must enable them to participate in this campaign.'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            actions: [
              TextButton(
                onPressed: () async {
                  await Geolocator.openLocationSettings();
                },
                child: const Text('OPEN SETTINGS'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700], foregroundColor: Colors.white),
                onPressed: () async {
                  serviceEnabled = await Geolocator.isLocationServiceEnabled();
                  if (mounted && serviceEnabled) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('RETRY'),
              ),
            ],
          ),
        );
        if (!serviceEnabled) {
          serviceEnabled = await Geolocator.isLocationServiceEnabled();
        }
      }

      // Ora che il servizio è attivo, gestiamo i permessi
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        if (mounted) setState(() => _hasLocationPermission = true);

        try {
          Position currentPosition = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 10),
          );

          if (mounted) {
            setState(() {
              _userLocation = LatLng(currentPosition.latitude, currentPosition.longitude);
            });
          }
        } catch (e) {
          debugPrint("Impossibile ottenere la posizione immediata: $e");
        }
      } else {
        // Se nega i permessi, potresti avvisarlo o riprovare
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are strictly required for this mission.'), backgroundColor: Colors.red),
          );
        }
      }
    }

  /// Restituisce l'icona corrispondente al tipo di sensore richiesto
  IconData _getSensorIcon(String sensorName) {
    switch (sensorName.toLowerCase()) {
      case 'photo': return Icons.camera_alt;
      case 'audio': return Icons.mic;
      case 'video': return Icons.videocam;
      default: return Icons.sensors;
    }
  }
  /// Costruisce la sezione della mappa interattiva (FlutterMap) con il poligono di area e la posizione del worker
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
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Looking for your location...')));
                      _requestLocationImmediately();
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
    if (_campaignData == null) return const Scaffold(body: Center(child: Text("Error: No mission found.")));

    final campaignType = _campaignData!['campaignType'] ?? 'Basic';
    final isPositional = campaignType == 'Pos';
    final title = _campaignData!['title'] ?? 'Senza titolo';
    final description = _campaignData!['description'] ?? 'Nessuna descrizione';

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Mission Details"),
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
                          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5)),
                          const SizedBox(height: 30),
                          const Text("What you will need to collect:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),

                          ..._sensors.map((sensor) {
                            final name = sensor['name'] ?? 'Sensore';
                            final instruction = sensor['instruction'] ?? 'No instructions';
                            final timeInterval = sensor['timeInterval'] ?? 0;
                            final spaceInterval = sensor['spaceInterval'] ?? 0;
                            final maxReadings = sensor['maxReadings'] ?? 1;

                            String timeConstraint = timeInterval > 0 ? "⏱ Every $timeInterval s  " : "";
                            String spaceConstraint = spaceInterval > 0 ? "📏 Every $spaceInterval m" : "";

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.blue.withValues(alpha: 0.1),
                                    child: Icon(_getSensorIcon(name), color: Colors.blue),
                                  ),
                                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(instruction),
                                      if (timeConstraint.isNotEmpty || spaceConstraint.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 8.0),
                                          child: Text(
                                            "$timeConstraint$spaceConstraint",
                                            style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.w600, fontSize: 13),
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: Text("${maxReadings}x", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                ),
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
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('GPS permissions required.')));
                      return;
                    }

                    if (isPositional) {
                      if (_userLocation == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('GPS not found; use the red crosshair on the map to force a search.')));
                        return;
                      }

                      if (isPositional) {
                        if (_userLocation == null) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('GPS not found; use the red crosshair on the map to force a search.')));
                          return;
                        }

                        // Leggiamo il buffer dal JSON della campagna
                        var bufferRaw = _campaignData!['buffer'];
                        double bufferMeters = bufferRaw != null ? double.tryParse(bufferRaw.toString()) ?? 0.0 : 0.0;

                        bool isInside = GeoUtils.isPointInBounds(
                          currentLat: _userLocation!.latitude,
                          currentLng: _userLocation!.longitude,
                          geojson: _campaignData!['geojson'],
                          bufferMeters: bufferMeters,
                        );

                        if (!isInside) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Come closer! You\'re outside the area.'), backgroundColor: Colors.red));
                          return;
                        }
                      }
                    }

                    // Passaggio alla schermata di raccolta task
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TaskScreen(
                          campaignId: widget.campaignId,
                          workerId: widget.workerId,
                          slotId: widget.slotId,
                          jobId: widget.jobId,
                          campaignData: _campaignData!,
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
                  child: const Text("Start Mission", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}