import 'package:flutter/material.dart';
import '../../services/api_service.dart';

/// rappresenta un modale (AlertDialog) che permette al manager
/// di valutare (rate) un job completato da un worker, esprimendo un giudizio ("OK" o "NOT OK") e inserendo un feedback testuale.
class JobRateDialog extends StatefulWidget {
  final Map<String, dynamic> job;
  final VoidCallback onRated;

  const JobRateDialog({super.key, required this.job, required this.onRated});

  @override
  State createState() => _JobRateDialogState();
}

class _JobRateDialogState extends State<JobRateDialog> {
  bool _isLoading = false;
  String _selectedRating = "OK"; // Valore predefinito del dropdown
  final TextEditingController _feedbackController = TextEditingController();

  Future<void> _submitRating() async {
    setState(() => _isLoading = true);
    final jobId = widget.job['_id'] ?? widget.job['id'];

    bool promote = (_selectedRating == "OK");

    final success = await ApiService.rateJob(
      jobId: jobId,
      promote: promote,
      comment: _feedbackController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      Navigator.pop(context);
      widget.onRated(); // Aggiorna la lista dei job nella schermata sotto
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Job rated successfully!")),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to submit rating. Try again.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ETICHETTA E MENU A TENDINA RATING
            const Text("Rating", style: TextStyle(fontSize: 14, color: Colors.black87)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue, width: 1.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRating,
                  isExpanded: true,
                  items: <String>['OK', 'NOT OK'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedRating = newValue;
                      });
                    }
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ETICHETTA E CAMPO FEEDBACK
            const Text("Feedback", style: TextStyle(fontSize: 14, color: Colors.black87)),
            const SizedBox(height: 6),
            TextField(
              controller: _feedbackController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.all(12),
              ),
              maxLines: 4,
            ),

            const SizedBox(height: 20),

            // PULSANTE RATE BLU
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
                onPressed: _isLoading ? null : _submitRating,
                child: _isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
                    : const Text("RATE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}