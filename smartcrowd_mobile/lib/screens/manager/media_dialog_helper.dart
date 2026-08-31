import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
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

  // Controller per Video
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;

  // Controller per Audio
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();
    _lowerName = widget.sensorName.toLowerCase();
    _mediaUrl = MediaService.getMediaUrl(sensorName: widget.sensorName, payloadId: widget.payload);
    _initMediaStream();
  }

  Future<void> _initMediaStream() async {
    if (_lowerName.contains('video')) {
      final headers = MediaService.getAuthHeaders();

      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(_mediaUrl),
        httpHeaders: headers,
      )..initialize().then((_) {
        if (mounted) {
          setState(() {
            _isVideoInitialized = true;
            _isLoading = false;
          });
          _videoController?.play();
        }
      }).catchError((error) {
        print("❌ Errore streaming video: $error");
        if (mounted) setState(() => _isLoading = false);
      });
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer.dispose();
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

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(30.0),
                child: CircularProgressIndicator(),
              )

            // 1. FOTO
            else if (_lowerName.contains('photo') || _lowerName.contains('image'))
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 350),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    _mediaUrl,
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

            // 2. VIDEO
            else if (_lowerName.contains('video'))
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300, maxWidth: 300),
                  child: _isVideoInitialized && _videoController != null
                      ? AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        VideoPlayer(_videoController!),
                        VideoProgressIndicator(_videoController!, allowScrubbing: true),
                      ],
                    ),
                  )
                      : const Center(child: CircularProgressIndicator()),
                )

              // 3. AUDIO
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
                          } else {
                            // Per l'audio passiamo la sorgente URL
                            await _audioPlayer.play(UrlSource(_mediaUrl));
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