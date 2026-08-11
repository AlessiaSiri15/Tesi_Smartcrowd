import 'dart:async';
import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../database/entities/campaign.dart';
import '../database/entities/campaign_sensor.dart';

class TaskScreen extends StatefulWidget {
  final AppDatabase database;
  final Campaign campaign;
  final List<CampaignSensor> sensors;

  const TaskScreen({
    Key? key,
    required this.database,
    required this.campaign,
    required this.sensors,
  }) : super(key: key);

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  Timer? _timer;
  Duration _remainingTime = const Duration(minutes: 30); // Fallback di default

  @override
  void initState() {
    super.initState();
    _initTimer();
  }

  @override
  void dispose() {
    // Fondamentale: spegnere il timer quando si esce dalla pagina per evitare crash
    _timer?.cancel();
    super.dispose();
  }

  // --- LOGICA DEL TIMER ---
  void _initTimer() {
    // 1. Decodifichiamo la stringa "timeToComplete" del database
    String timeStr = widget.campaign.timeToComplete;

    if (timeStr.contains(':')) {
      // Se è in formato "HH:mm:ss" o "mm:ss"
      List<String> parts = timeStr.split(':');
      if (parts.length == 3) {
        _remainingTime = Duration(
          hours: int.tryParse(parts[0]) ?? 0,
          minutes: int.tryParse(parts[1]) ?? 0,
          seconds: int.tryParse(parts[2]) ?? 0,
        );
      } else if (parts.length == 2) {
        _remainingTime = Duration(
          minutes: int.tryParse(parts[0]) ?? 0,
          seconds: int.tryParse(parts[1]) ?? 0,
        );
      }
    } else {
      // Se è un numero semplice (assumiamo siano minuti, es. "30")
      int? minutes = int.tryParse(timeStr);
      if (minutes != null) {
        _remainingTime = Duration(minutes: minutes);
      }
    }

    // 2. Facciamo partire il conto alla rovescia (1 tick al secondo)
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        setState(() {
          _remainingTime -= const Duration(seconds: 1);
        });
      } else {
        // IL TEMPO È SCADUTO
        _timer?.cancel();
        _showTimeoutDialog();
      }
    });
  }

  // Formatta la Duration in una stringa leggibile "MM:SS" (es. "14:05")
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));

    if (duration.inHours > 0) {
      return "${duration.inHours}:$minutes:$seconds";
    }
    return "$minutes:$seconds";
  }

  // --- POPUP E CONTROLLI USCITA ---
  Future<void> _showExitConfirmation() async {
    final bool? shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Annullare la missione?'),
          content: const Text('Se esci ora perderai tutti i dati raccolti finora.\nSei sicuro di voler annullare il lavoro?'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('NO, CONTINUA'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('SÌ, ANNULLA'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  // Mostra questo avviso se il timer arriva a zero, e poi forza l'uscita
  void _showTimeoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // L'utente non può cliccare fuori per chiuderlo
      builder: (context) {
        return AlertDialog(
          title: const Text('Tempo Scaduto!'),
          content: const Text('Il tempo limite per questa missione è terminato. Il lavoro sarà annullato.'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Chiude il dialog
                Navigator.of(context).pop(); // Esce dalla schermata Task
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('TORNA ALLA MAPPA'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determiniamo se il timer deve diventare rosso (es. mancano meno di 5 minuti)
    final bool isTimeRunningOut = _remainingTime.inMinutes < 5;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showExitConfirmation();
      },
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Text("Raccolta Dati"),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _showExitConfirmation,
          ),
          actions: [
            // --- BADGE DEL TIMER NELL'APPBAR ---
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isTimeRunningOut ? Colors.red.withValues(alpha: 0.1) : Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isTimeRunningOut ? Colors.red : Colors.blue,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: isTimeRunningOut ? Colors.red : Colors.blue[700],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(_remainingTime),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isTimeRunningOut ? Colors.red : Colors.blue[800],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.campaign.title,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.campaign.description,
                  style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5),
                ),

                // (Nel prossimo step inseriremo qui i sensori e il tasto Invia Dati)
              ],
            ),
          ),
        ),
      ),
    );
  }
}