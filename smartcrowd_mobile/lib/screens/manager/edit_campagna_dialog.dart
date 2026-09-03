import 'package:flutter/material.dart';
import '../../services/api_service.dart';

/// rappresenta un modale (AlertDialog) che permette al manager
/// di modificare i dati principali di una campagna esistente (come titolo e descrizione).
class EditCampagnaDialog extends StatefulWidget {
  // Mappiamo i dati dinamici della campagna ricevuti dal server (JSON / Map)
  final Map<String, dynamic> campagna;

  const EditCampagnaDialog({super.key, required this.campagna});

  @override
  State createState() => _EditCampagnaDialogState();
}

class _EditCampagnaDialogState extends State<EditCampagnaDialog> {
  late TextEditingController _titoloController;
  late TextEditingController _descrizioneController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Leggiamo i campi in base alle chiavi JSON restituite da MongoDB
    _titoloController = TextEditingController(text: widget.campagna['title'] ?? '');
    _descrizioneController = TextEditingController(text: widget.campagna['description'] ?? '');
  }

  @override
  void dispose() {
    _titoloController.dispose();
    _descrizioneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AlertDialog(
        title: const Text("Edit Campaign"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titoloController,
                decoration: const InputDecoration(labelText: "Title"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descrizioneController,
                decoration: const InputDecoration(labelText: "Description"),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () async {
              setState(() {
                _isLoading = true;
              });

              // Estrapoliamo l'ID della campagna dal documento MongoDB
              final campaignId = widget.campagna['_id'] ?? widget.campagna['id'];

              // Chiamata API al server sulla rotta /api/crowdsourcer/editCampaign
              bool success = await ApiService.editCampaign(
                campaignId: campaignId.toString(),
                title: _titoloController.text.trim(),
                description: _descrizioneController.text.trim(),
              );

              if (!mounted) return;

              setState(() {
                _isLoading = false;
              });

              if (success) {
                print("DEBUG: Modifica salvata sul server con successo!");
                Navigator.pop(context, true); // Restituisce true per ricaricare la lista nella Dashboard
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Failed to update campaign on server."),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: _isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            )
                : const Text("Save"),
          ),
        ],
      ),
    );
  }
}