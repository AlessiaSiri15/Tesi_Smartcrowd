import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';

class AddCampaignPage extends StatefulWidget {
  const AddCampaignPage({super.key});

  @override
  State createState() => _AddCampaignPageState();
}

class _AddCampaignPageState extends State<AddCampaignPage> {
  final GlobalKey<FormState> _formKey = GlobalKey();
  final _titoloController = TextEditingController();
  final _descrizioneController = TextEditingController();
  final _domandaController = TextEditingController();
  final _bufferTextController = TextEditingController();
  final _tempoController = TextEditingController();
  final _numPosizioneController = TextEditingController();

  String _tipoSelezionato = 'WorldWide';
  final List<String> _tipiDisponibili = [
    'WorldWide',
    'NoPos',
    'NoPosGeofenced',
    'PositionRequired'
  ];

  int? _bufferSelezionato;
  DateTime? _dataInizio;
  DateTime? _dataFine;
  bool _isLoading = false;

  // Lista di sensori predefinita o vuota da inviare al server
  final List<Map<String, dynamic>> _sensori = [
    {
      "name": "Accelerometer",
      "maxReadings": 3,
      "timeInterval": 15,
      "spaceInterval": 2
    }
  ];

  String _formattaTempoDaCifre(String valore) {
    final cifre = valore.replaceAll(RegExp(r'\D'), '');
    final ore = cifre.length > 2 ? cifre.substring(0, 2) : (cifre.isNotEmpty ? cifre : '');
    final minuti = cifre.length > 2 ? cifre.substring(2, cifre.length > 4 ? 4 : cifre.length) : '';
    final secondi = cifre.length > 4 ? cifre.substring(4, cifre.length > 6 ? 6 : cifre.length) : '';
    final buffer = StringBuffer();
    if (ore.isNotEmpty) buffer.write(ore);
    if (cifre.length > 2) buffer.write(':');
    if (minuti.isNotEmpty) buffer.write(minuti);
    if (cifre.length > 4) buffer.write(':');
    if (secondi.isNotEmpty) buffer.write(secondi);
    return buffer.toString();
  }

  int? _parseTempoInSecondi(String valore) {
    final parti = valore.trim().split(':');
    if (parti.length != 3) return null;
    final ore = int.tryParse(parti[0]);
    final minuti = int.tryParse(parti[1]);
    final secondi = int.tryParse(parti[2]);
    if (ore == null || minuti == null || secondi == null) return null;
    return (ore * 3600) + (minuti * 60) + secondi;
  }

  Future<void> _selezionaData(BuildContext context, bool isInizio) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isInizio) {
          _dataInizio = picked;
        } else {
          _dataFine = picked;
        }
      });
    }
  }

  String _formattaData(DateTime? data) {
    if (data == null) return "Select date";
    return "${data.year}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}T00:00:00.000Z";
  }

  void _salvaCampagna() async {
    if (_formKey.currentState!.validate()) {
      if (_dataInizio == null || _dataFine == null) {
        _showErrorSnackBar("Please select both start and end dates.");
        return;
      }

      setState(() {
        _isLoading = true;
      });

      bool success = await ApiService.createCampaign(
        title: _titoloController.text.trim(),
        description: _descrizioneController.text.trim(),
        campaignType: _tipoSelezionato,
        begin: _formattaData(_dataInizio),
        end: _formattaData(_dataFine),
        buffer: _bufferSelezionato ?? 1,
        totalJobs: int.tryParse(_numPosizioneController.text) ?? 5,
        sensors: _sensori,
        question: _domandaController.text.trim(),
        geojsonCoordinates: [],
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (success) {
        Navigator.pop(context, true); // Torna alla dashboard e ricarica
      } else {
        _showErrorSnackBar("Failed to create campaign on server.");
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  @override
  void dispose() {
    _titoloController.dispose();
    _descrizioneController.dispose();
    _domandaController.dispose();
    _bufferTextController.dispose();
    _tempoController.dispose();
    _numPosizioneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create New Campaign', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                TextFormField(
                  controller: _titoloController,
                  decoration: const InputDecoration(labelText: 'Title *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descrizioneController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter a description' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _tipoSelezionato,
                  decoration: const InputDecoration(labelText: 'Campaign Type *', border: OutlineInputBorder()),
                  items: _tipiDisponibili.map((String tipo) {
                    return DropdownMenuItem<String>(
                      value: tipo,
                      child: Text(tipo),
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => _tipoSelezionato = v!),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text("Start *: ${_dataInizio != null ? _formattaData(_dataInizio).substring(0, 10) : 'Select'}"),
                        onPressed: () => _selezionaData(context, true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text("End *: ${_dataFine != null ? _formattaData(_dataFine).substring(0, 10) : 'Select'}"),
                        onPressed: () => _selezionaData(context, false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _bufferTextController,
                  readOnly: true,
                  decoration: const InputDecoration(
                      labelText: 'Buffer *',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.arrow_drop_down)),
                  validator: (v) => _bufferSelezionato == null ? 'Select a buffer' : null,
                  onTap: () async {
                    final val = await showDialog<int>(
                        context: context,
                        builder: (bc) => AlertDialog(
                          title: const Text('Select Buffer'),
                          content: SizedBox(
                              width: double.maxFinite,
                              height: 200,
                              child: ListView.builder(
                                  itemCount: 5,
                                  itemBuilder: (c, i) => ListTile(
                                      title: Text('${(i + 1) * 10} km'),
                                      onTap: () => Navigator.pop(bc, (i + 1) * 10)))),
                        ));
                    if (val != null) {
                      setState(() {
                        _bufferSelezionato = val;
                        _bufferTextController.text = '$val km';
                      });
                    }
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _tempoController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    TextInputFormatter.withFunction((o, n) {
                      final f = _formattaTempoDaCifre(n.text);
                      return TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
                    })
                  ],
                  decoration: const InputDecoration(labelText: 'Time (hh:mm:ss) *', border: OutlineInputBorder()),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter required time';
                    if (_parseTempoInSecondi(v) == null) return 'Invalid format';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _numPosizioneController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Number of Positions *', border: OutlineInputBorder()),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter number of positions';
                    if (int.tryParse(v) == null) return 'Enter a valid number';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _domandaController,
                  keyboardType: TextInputType.text,
                  decoration: const InputDecoration(labelText: 'Question (Optional)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 35),
                ElevatedButton(
                  onPressed: _isLoading ? null : _salvaCampagna,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                      : const Text('Save Campaign', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}