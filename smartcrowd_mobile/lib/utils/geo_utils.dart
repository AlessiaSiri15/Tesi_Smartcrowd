import 'package:latlong2/latlong.dart';

class GeoUtils {
  /// Verifica se una posizione corrente si trova all'interno di un'area GeoJSON (Polygon o MultiPoint)
  /// tenendo conto di un eventuale buffer in metri.
  static bool isPointInBounds({
    required double currentLat,
    required double currentLng,
    required dynamic geojson,
    double bufferMeters = 0.0,
  }) {
    if (geojson == null || geojson['coordinates'] == null) {
      return true; // Nessuna restrizione geografica
    }

    try {
      final String type = geojson['type'] ?? '';
      final List coordinates = geojson['coordinates'];

      if (coordinates.isEmpty) return true;

      List polygonPoints = [];

      if (type == 'Polygon') {
        // Il primo anello del poligono (exterior ring)
        final List exteriorRing = coordinates[0];
        for (var coord in exteriorRing) {
          polygonPoints.add(LatLng((coord[1] as num).toDouble(), (coord[0] as num).toDouble()));
        }
      } else if (type == 'MultiPoint') {
        // Se è un MultiPoint, usiamo i punti come vertici di un'area o controlliamo la distanza con buffer
        for (var coord in coordinates) {
          polygonPoints.add(LatLng((coord[1] as num).toDouble(), (coord[0] as num).toDouble()));
        }
      }

      if (polygonPoints.isEmpty) return true;

      LatLng userPoint = LatLng(currentLat, currentLng);

      // Se abbiamo un MultiPoint con pochi punti o vogliamo gestire il buffer come raggio di tolleranza attorno ai punti/area:
      if (type == 'MultiPoint' && polygonPoints.length < 3) {
        for (var pt in polygonPoints) {
          double distance = const Distance().as(LengthUnit.Meter, userPoint, pt);
          if (distance <= (50.0 + bufferMeters)) {
            return true;
          }
        }
        return false;
      }

      // Algoritmo Ray-Casting standard per il Polygon
      return _rayCastCheck(userPoint, polygonPoints);
    } catch (e) {
      return true; // In caso di errore nel parsing, non blocchiamo l'utente
    }
  }

  static bool _rayCastCheck(LatLng point, List polygon) {
    int intersectCount = 0;
    for (int i = 0; i < polygon.length; i++) {
      LatLng vertA = polygon[i];
      LatLng vertB = polygon[(i + 1) % polygon.length];

      if (_intersectRay(point, vertA, vertB)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2) == 1;
  }

  static bool _intersectRay(LatLng point, LatLng vertA, LatLng vertB) {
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
}