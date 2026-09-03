import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
/// consente all'utente di visualizzare e disegnare/modificare
/// i confini geografici (bounding polygon) di una campagna direttamente su una mappa interattiva
class MapEditorPage extends StatefulWidget {
  final List<dynamic> initialBounds;

  const MapEditorPage({super.key, required this.initialBounds});

  @override
  State createState() => _MapEditorPageState();
}

class _MapEditorPageState extends State<MapEditorPage> {
  List _bounds = []; // Lista interna dei punti convertiti in oggetti LatLng di latlong2

  @override
  void initState() {
    super.initState();
    // Conversione e parsing dei confini iniziali ricevuti dal server/chiamante
    _bounds = widget.initialBounds.map((coord) {
      if (coord is List && coord.length >= 2) {
        return LatLng(coord[1].toDouble(), coord[0].toDouble());
      }
      return const LatLng(0, 0);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Draw Boundaries"),
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: () {
                final result = _bounds.map((l) => [l.longitude, l.latitude]).toList();
                Navigator.pop(context, result);
              },
            )
          ],
        ),
        body: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: const LatLng(44.8015, 10.3279), // Parma
                initialZoom: 13,
                onTap: (tapPosition, point) {
                  setState(() {
                    _bounds.add(point);
                  });
                },
              ),
              children: [
                // Layer delle Tile di OpenStreetMap
                TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  userAgentPackageName: 'com.example.smartcrowd_mobile',
                ),
                MarkerLayer(
                  markers: _bounds.map((point) => Marker(
                    point: point,
                    width: 40,
                    height: 40,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 30),
                  )).toList(),
                ),
                PolygonLayer(
                  polygons: [
                    if (_bounds.length >= 3)
                      Polygon(
                        points: List.from(_bounds),
                        color: Colors.blue.withOpacity(0.3),
                        borderColor: Colors.blue,
                        borderStrokeWidth: 2,
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 16,
              right: 16,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.white,
                foregroundColor: Colors.red,
                child: const Icon(Icons.refresh),
                onPressed: () {
                  setState(() {
                    _bounds.clear();
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}