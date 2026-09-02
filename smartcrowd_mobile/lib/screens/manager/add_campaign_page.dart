import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';
import 'add_sensori.dart'; // Assicurati che il percorso sia corretto rispetto alla cartella
import 'map_editor_page.dart'; // Assicurati che il percorso sia corretto rispetto alla cartella

class AddCampaignPage extends StatefulWidget {
  const AddCampaignPage({super.key});

  @override
  State createState() => _AddCampaignPageState();
}

class _AddCampaignPageState extends State<AddCampaignPage> {
  // CORRETTO: Tipizzato esplicitamente come FormState per far funzionare il validate()
  final GlobalKey<FormState> _formKey = GlobalKey();

  final _titoloController = TextEditingController();
  final _descrizioneController = TextEditingController();
  final _domandaController = TextEditingController();
  final _bufferTextController = TextEditingController();
  final _tempoController = TextEditingController();
  final _numPosizioneController = TextEditingController();

  String _tipoSelezionato = 'WorldWide';
  final Map<String, String> _tipiDisponibili = {
    'WorldWide': 'WorldWide',
    'Pos': 'Pos',
    'NoPos': 'No Pos',
    'NoPosGeofenced': 'No Pos but Geofenced',
  };

  int? _bufferSelezionato = 100;
  DateTime? _dataInizio;
  DateTime? _dataFine;
  bool _isLoading = false;

  // Liste dinamiche per la mappa e i sensori configurati dall'utente
  List<dynamic> _listaPuntiMappa = [];
  List<Map<String, dynamic>> _sensori = [];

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
    if (valore.trim().isEmpty) return null;

    // Puliamo la stringa tenendo conto dei due punti o estraendo solo i numeri
    final parti = valore.trim().split(':');

    if (parti.length == 3) {
      final ore = int.tryParse(parti[0]) ?? 0;
      final minuti = int.tryParse(parti[1]) ?? 0;
      final secondi = int.tryParse(parti[2]) ?? 0;
      return (ore * 3600) + (minuti * 60) + secondi;
    } else if (parti.length == 2) {
      final minuti = int.tryParse(parti[0]) ?? 0;
      final secondi = int.tryParse(parti[1]) ?? 0;
      return (minuti * 60) + secondi;
    }

    // Fallback estremo: se l'utente ha scritto un numero puro senza due punti (es. minuti o secondi)
    final soloCifre = int.tryParse(valore.replaceAll(RegExp(r'\D'), ''));
    if (soloCifre != null) {
      return soloCifre * 60; // Lo consideriamo in minuti per sicurezza
    }

    return null;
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

      // Validazione mappa obbligatoria se il tipo richiede geofence
      bool isMapRequired = _tipoSelezionato == 'Pos' || _tipoSelezionato == 'NoPosGeofenced';
      if (isMapRequired && _listaPuntiMappa.isEmpty) {
        _showErrorSnackBar("Geolocation bounds polygon must have at least 3 points!");
        return;
      }

      // Validazione sensori obbligatori
      if (_sensori.isEmpty) {
        _showErrorSnackBar("No sensors have been added!");
        return;
      }

      setState(() {
        _isLoading = true;
      });

// Leggiamo brutalmente quello che c'è scritto nel controller del tempo
      String testoTempo = _tempoController.text.trim();
      print("🚨 VALORE GREZZO NEL TEXTFIELD DEL TEMPO: '$testoTempo'");

      int totalSeconds = 0;
      if (testoTempo.contains(':')) {
        final parti = testoTempo.split(':');
        if (parti.length == 3) {
          int ore = int.tryParse(parti[0]) ?? 0;
          int minuti = int.tryParse(parti[1]) ?? 0;
          int secondi = int.tryParse(parti[2]) ?? 0;
          totalSeconds = (ore * 3600) + (minuti * 60) + secondi;
        }
      }

      print("🚨 SECONDI TOTALI CONVERTITI: $totalSeconds");

      // Se per qualche motivo è 0 o vuoto, forziamo 15 minuti (900 secondi) per il test
      if (totalSeconds <= 0) {
        totalSeconds = 900;
      }

      // Creiamo la data esatta partendo dall'epoca Unix (1970-01-01)
      DateTime timeToCompleteDate = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true).add(Duration(seconds: totalSeconds));

      String formattedTTC = timeToCompleteDate.toIso8601String();
      print("🚨 STRINGA ISO FINALE INVIATA AL SERVER: $formattedTTC");
      bool success = await ApiService.createCampaign(
        title: _titoloController.text.trim(),
        description: _descrizioneController.text.trim(),
        campaignType: _tipoSelezionato,
        begin: _formattaData(_dataInizio),
        end: _formattaData(_dataFine),
        buffer: _bufferSelezionato ?? 100,
        totalJobs: int.tryParse(_numPosizioneController.text) ?? 1,
        sensors: _sensori,
        timeToComplete: timeToCompleteDate.toIso8601String(), // Passiamo la stringa ISO generata dall'oggetto DateTime UTC
        question: _domandaController.text.trim().isEmpty ? null : _domandaController.text.trim(),
        geojsonCoordinates: _listaPuntiMappa,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (success) {
        Navigator.pop(context, true); // Torna alla dashboard e ricarica la lista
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
    bool showMap = _tipoSelezionato == 'Pos' || _tipoSelezionato == 'NoPosGeofenced';

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create a Campaign', style: TextStyle(fontWeight: FontWeight.bold)),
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
                  decoration: const InputDecoration(labelText: 'Campaign title *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter a title' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descrizioneController,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Campaign description *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter a description' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _tipoSelezionato,
                  decoration: const InputDecoration(labelText: 'Campaign type *', border: OutlineInputBorder()),
                  items: _tipiDisponibili.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key, // Questo è il valore tecnico che viene salvato in _tipoSelezionato e inviato al server
                      child: Text(entry.value), // Questo è il testo pulito che l'utente legge a schermo
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => _tipoSelezionato = v!),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text("Start: ${_dataInizio != null ? _formattaData(_dataInizio).substring(0, 10) : 'Select'}"),
                        onPressed: () => _selezionaData(context, true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today),
                        label: Text("End: ${_dataFine != null ? _formattaData(_dataFine).substring(0, 10) : 'Select'}"),
                        onPressed: () => _selezionaData(context, false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // SEZIONE MAPPA (Visibile solo se Pos o NoPosGeofenced)
                if (showMap) ...[
                  ElevatedButton.icon(
                    icon: const Icon(Icons.map),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[200], foregroundColor: Colors.black87),
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MapEditorPage(initialBounds: _listaPuntiMappa),
                        ),
                      );
                      if (result != null) {
                        setState(() => _listaPuntiMappa = result);
                      }
                    },
                    label: Text(_listaPuntiMappa.isEmpty ? "Set Geolocation bounds *" : "${_listaPuntiMappa.length} points saved"),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: _bufferSelezionato,
                    decoration: const InputDecoration(labelText: 'Buffer (km)', border: OutlineInputBorder()),
                    items: [100, 200, 300, 400, 500, 600, 700, 800, 900, 1000].map((int buf) {
                      return DropdownMenuItem<int>(
                        value: buf,
                        child: Text('$buf km'),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _bufferSelezionato = v),
                  ),
                  const SizedBox(height: 16),
                ],

                // SEZIONE SENSORI
                OutlinedButton.icon(
                  icon: const Icon(Icons.sensors),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  label: Text(_sensori.isEmpty ? 'Add Sensors *' : '${_sensori.length} Sensors added'),
                  onPressed: () async {
                    final risultato = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddSensoriPage(initialSensori: _sensori),
                      ),
                    );
                    if (risultato is List<Map<String, dynamic>>) {
                      setState(() => _sensori = risultato);
                    }
                  },
                ),
                const SizedBox(height: 16),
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
                  decoration: const InputDecoration(labelText: 'Time to Complete (hh:mm:ss) *', border: OutlineInputBorder()),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter required time';
                    if (_parseTempoInSecondi(v) == null) return 'Invalid format';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _numPosizioneController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Number of positions *', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter number of positions' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _domandaController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Question (Optional)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 30),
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
                      : const Text('Add campaign', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}