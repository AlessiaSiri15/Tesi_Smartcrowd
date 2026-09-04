import 'package:flutter/material.dart';
import 'sensor_form_dialog.dart';

/// rappresenta la schermata di gestione dei sensori per una campagna (lato manager),
/// consentendo di aggiungere nuovi sensori configurati tramite modale o di rimuovere quelli esistenti.
class AddSensoriPage extends StatefulWidget {
  final List<Map<String, dynamic>> initialSensori;
  const AddSensoriPage({super.key, required this.initialSensori});

  @override
  State createState() => _AddSensoriPageState();
}

class _AddSensoriPageState extends State<AddSensoriPage> {
  late List<Map<String, dynamic>> _sensori;

  // Lista dei sensori supportati dal server
  final List<String> _sensoriDisponibili = ["Accelerometer", "Gyroscope", "Magnetometer", "AmbientLightSensor", "GravitySensor", "LinearAccelerationSensor", "RelativeOrientationSensor", "AbsoluteOrientationSensor", "Photo", "Audio", "Video" ];

  @override
  void initState() {
    super.initState();
    _sensori = List.from(widget.initialSensori);
  }

  @override
  Widget build(BuildContext context) {
    // Filtriamo i sensori già aggiunti
    final usati = _sensori.map((s) => s['name'] as String).toSet();
    final disponibili = _sensoriDisponibili.where((t) => !usati.contains(t)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Sensor Management"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, _sensori), // Restituisce la lista aggiornata
        ),
      ),
      body: ListView.builder(
        itemCount: _sensori.length,
        itemBuilder: (context, index) {
          final s = _sensori[index];
          return ListTile(
            title: Text(s['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("Readings: ${s['maxReadings']} | Time: ${s['timeInterval']}s | Space: ${s['spaceInterval']}m"),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => setState(() => _sensori.removeAt(index)),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: disponibili.isEmpty ? null : () async {
          final result = await showDialog<Map<String, dynamic>>(
            context: context,
            builder: (context) => SensorFormDialog(disponibili: disponibili),
          );
          if (result != null) {
            setState(() => _sensori.add(result));
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}