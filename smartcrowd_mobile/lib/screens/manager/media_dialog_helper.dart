import 'dart:io';
import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import '../../services/api_service.dart';
import '../../services/media_service.dart';

class MediaDialogHelper {
  static void show(BuildContext context, String sensorName, dynamic payload) {
    showDialog(
      context: context,
      builder: (context) => _MediaDialogContent(sensorName: sensorName, payload: payload),
    );
  }
}

class _MediaDialogContent extends StatefulWidget {
  final String sensorName;
  final dynamic payload;

  const _MediaDialogContent({required this.sensorName, required this.payload});

  @override
  State<_MediaDialogContent> createState() => _MediaDialogContentState();
}

class _MediaDialogContentState extends State<_MediaDialogContent> {
  late String _mediaUrl;
  late String _lowerName;
  bool _isLoading = true;

  // Controller per BetterPlayer (Video)
  BetterPlayerController? _betterPlayerController;

  // Controller per Audio
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();

    _lowerName = widget.sensorName.toLowerCase();
    _mediaUrl = MediaService.getMediaUrl(
      sensorName: widget.sensorName,
      payloadId: widget.payload.toString(),
    );

    // Se è un video o un audio, scarichiamo prima il file in locale con tutti gli header protetti!
    if (_lowerName.contains('video') || _lowerName.contains('audio')) {
      _initMediaFile();
    } else {
      _isLoading = false;
    }
  }

  Future<void> _initMediaFile() async {
    try {
      final isVideo = _lowerName.contains('video');
      final endpoint = isVideo ? 'getVideo' : 'getAudio';
      final ext = isVideo ? 'mp4' : 'wav';

      final url = Uri.parse("${ApiService.baseUrl}/api/crowdsourcer/$endpoint?id=${widget.payload}");

      Map<String, String> headers = ApiService.getAuthHeaders();
      headers['Range'] = 'bytes=0-999999999';

      final response = await http.get(url, headers: headers);

      if (response.statusCode == 200 || response.statusCode == 206) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/${widget.payload}.$ext');
        await file.writeAsBytes(response.bodyBytes);

        if (isVideo) {
          BetterPlayerConfiguration betterPlayerConfiguration = const BetterPlayerConfiguration(
            aspectRatio: 16 / 9,
            fit: BoxFit.contain,
            autoPlay: true,
            looping: false,
          );

          BetterPlayerDataSource dataSource = BetterPlayerDataSource(
            BetterPlayerDataSourceType.file,
            file.path,
          );

          _betterPlayerController = BetterPlayerController(betterPlayerConfiguration)
            ..setupDataSource(dataSource);
        } else {
          // Prepariamo l'audio player con il file locale salvato (.wav)
          await _audioPlayer.setSource(DeviceFileSource(file.path));
        }
      }
    } catch (e) {
      print("❌ Errore caricamento file multimediale: $e");
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _initVideoFile() async {
    try {
      // Usiamo l'URL corretto con il prefisso /api/
      final url = Uri.parse("${ApiService.baseUrl}/api/crowdsourcer/getVideo?id=${widget.payload}");

      // Recuperiamo gli header di autenticazione e aggiungiamo il Range richiesto dal server
      Map<String, String> headers = ApiService.getAuthHeaders();
      headers['Range'] = 'bytes=0-999999999';

      final response = await http.get(url, headers: headers);

      if (response.statusCode == 200 || response.statusCode == 206) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/${widget.payload}.mp4');
        await file.writeAsBytes(response.bodyBytes);

        BetterPlayerConfiguration betterPlayerConfiguration = const BetterPlayerConfiguration(
          aspectRatio: 16 / 9,
          fit: BoxFit.contain,
          autoPlay: true,
          looping: false,
        );

        BetterPlayerDataSource dataSource = BetterPlayerDataSource(
          BetterPlayerDataSourceType.file,
          file.path,
        );

        _betterPlayerController = BetterPlayerController(betterPlayerConfiguration)
          ..setupDataSource(dataSource);
      }
    } catch (e) {
      print("❌ Errore caricamento video: $e");
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _betterPlayerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.sensorName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            if (_isLoading && _lowerName.contains('video'))
              const Padding(
                padding: EdgeInsets.all(30.0),
                child: CircularProgressIndicator(),
              )

            // 1. FOTO (Inalterata e perfettamente funzionante)
            else if (_lowerName.contains('photo') || _lowerName.contains('image'))
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 350),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    _mediaUrl,
                    headers: ApiService.getAuthHeaders(),
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (context, error, stackTrace) => const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        "Impossibile caricare l'immagine dal server.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              )

            // 2. VIDEO (Gestito tramite BetterPlayer con file locale scaricato correttamente)
            else if (_lowerName.contains('video'))
                _betterPlayerController != null
                    ? ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300, maxWidth: 300),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: BetterPlayer(controller: _betterPlayerController!),
                  ),
                )
                    : const Text(
                  "Impossibile caricare il video.",
                  style: TextStyle(color: Colors.red, fontSize: 12),
                )

              // 3. AUDIO (Ora gestito tramite file locale scaricato con successo)
              else if (_lowerName.contains('audio'))
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.audiotrack, size: 64, color: Colors.blue),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (_isPlayingAudio) {
                            await _audioPlayer.pause();
                            setState(() => _isPlayingAudio = false);
                          } else {
                            await _audioPlayer.resume(); // Riprende dal file locale pre-caricato
                            setState(() => _isPlayingAudio = true);
                          }
                        },
                        icon: Icon(_isPlayingAudio ? Icons.pause : Icons.play_arrow),
                        label: Text(_isPlayingAudio ? "Pausa Audio" : "Riproduci Audio"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[700],
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),

            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CHIUDI"),
            ),
          ],
        ),
      ),
    );
  }
}