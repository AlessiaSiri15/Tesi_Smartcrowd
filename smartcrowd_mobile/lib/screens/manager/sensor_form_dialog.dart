import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SensorFormDialog extends StatefulWidget {
  final List<String> disponibili; // Lista dei tipi di sensori ancora non usati
  const SensorFormDialog({super.key, required this.disponibili});

  @override
  State createState() => _SensorFormDialogState();
}

class _SensorFormDialogState extends State<SensorFormDialog> {
  late String _chosenType;
  final _readingsController = TextEditingController(text: '1');
  final _timeIntervalController = TextEditingController(text: '1');
  final _spaceIntervalController = TextEditingController(text: '1');
  final _instructionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Imposta di default il primo sensore disponibile come in React
    _chosenType = widget.disponibili.isNotEmpty ? widget.disponibili[0] : '';
  }

  @override
  void dispose() {
    _readingsController.dispose();
    _timeIntervalController.dispose();
    _spaceIntervalController.dispose();
    _instructionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Controllo identico a React per mostrare il campo istruzioni
    final bool showInstructions = _chosenType == "Photo" ||
        _chosenType == "Video" ||
        _chosenType == "Audio";

    return AlertDialog(
      title: const Text("Add Sensor"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Sensor type", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: widget.disponibili.contains(_chosenType) ? _chosenType : (widget.disponibili.isNotEmpty ? widget.disponibili[0] : null),
              decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
              items: widget.disponibili.map((String type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Text(type),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _chosenType = val;
                    _instructionController.clear();
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            const Text("Number of readings", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _readingsController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 16),
            const Text("Time interval (seconds)", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _timeIntervalController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 16),
            const Text("Space interval (meters)", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _spaceIntervalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            ),
            if (showInstructions) ...[
              const SizedBox(height: 16),
              const Text("Instructions", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _instructionController,
                maxLines: 3,
                decoration: const InputDecoration(border: OutlineInputBorder(), hintText: "Optional instructions"),
              ),
            ],
          ],
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            // Se non ci sono tipi disponibili o non è scelto nulla, onPressed diventa null (bottone disabilitato automaticamente in Flutter)
            onPressed: (widget.disponibili.isEmpty || _chosenType.isEmpty)
                ? null
                : () {
              final instructionText = _instructionController.text.trim();
              final sensorData = {
                "name": _chosenType,
                "maxReadings": int.tryParse(_readingsController.text) ?? 1,
                "timeInterval": int.tryParse(_timeIntervalController.text) ?? 1,
                "spaceInterval": double.tryParse(_spaceIntervalController.text.replaceAll(',', '.')) ?? 1,
                if (instructionText.isNotEmpty) "instruction": instructionText,
              };
              Navigator.pop(context, sensorData);
            },
            child: const Text("add"),
          ),
        ),
      ],
    );
  }
}