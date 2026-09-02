import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';

// =============================================================================
// PLAYER VIDEO
// =============================================================================

/// [VideoPlayerDialog]
/// Finestra di dialogo (Dialog) dedicata all'anteprima e alla riproduzione
/// dei file video registrati durante le missioni di crowdsourcing.
class VideoPlayerDialog extends StatefulWidget {
  final File file;
  const VideoPlayerDialog({Key? key, required this.file}) : super(key: key);

  @override
  State<VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<VideoPlayerDialog> {
  // Controller per la gestione dello stream e dello stato del video
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    // Inizializzazione del controller tramite il file locale e avvio automatico della riproduzione al termine del caricamento
    _controller = VideoPlayerController.file(widget.file)..initialize().then((_) {
      setState(() {});
      _controller.play();
    });
  }

  @override
  void dispose() {
    // Rilascio delle risorse di memoria associate al controller video
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        // Mostra il lettore video se inizializzato, altrimenti mostra un indicatore di caricamento
        children: [
          if (_controller.value.isInitialized)
            AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller)
            )
          else
            const Padding(
                padding: EdgeInsets.all(50),
                child: CircularProgressIndicator()
            ),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Chiudi")
          )
        ],
      ),
    );
  }
}

// =============================================================================
// PLAYER AUDIO
// =============================================================================
/// [AudioPlayerDialog]
/// Finestra di dialogo per la riproduzione delle registrazioni audio acquisite sul campo.
class AudioPlayerDialog extends StatefulWidget {
  final File file;
  const AudioPlayerDialog({Key? key, required this.file}) : super(key: key);

  @override
  State<AudioPlayerDialog> createState() => _AudioPlayerDialogState();
}

class _AudioPlayerDialogState extends State<AudioPlayerDialog> {
  final AudioPlayer _player = AudioPlayer();
  bool isPlaying = true;

  @override
  void initState() {
    super.initState();
    _player.play(DeviceFileSource(widget.file.path));
    _player.onPlayerComplete.listen((event) {
      if (mounted) setState(() => isPlaying = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Registrazione Audio", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            IconButton(
              iconSize: 50,
              icon: Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  color: Colors.blue
              ),
              onPressed: () {
                if (isPlaying) {
                  _player.pause();
                } else {
                  _player.resume();
                }
                setState(() => isPlaying = !isPlaying);
              },
            ),
            const SizedBox(height: 10),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Chiudi")
            )
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// LETTORE DATI SENSORI (CSV)
// =============================================================================
/// [CsvViewerDialog]
/// Componente di visualizzazione testuale per i log o i dati grezzi dei sensori salvati in formato strutturato (es. CSV o JSON).
class CsvViewerDialog extends StatelessWidget {
  final File file;
  const CsvViewerDialog({Key? key, required this.file}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
                "Dati Sensore Registrati",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(8)
                ),
                child: SingleChildScrollView(
                  child: FutureBuilder<String>(
                    future: file.readAsString(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Text("Errore nella lettura del file.", style: TextStyle(color: Colors.red));
                      }
                      return Text(
                        snapshot.data ?? "",
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Colors.greenAccent
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Chiudi")
            )
          ],
        ),
      ),
    );
  }
}