import 'dart:io';
import 'package:flutter/material.dart';

class SensorTaskCard extends StatelessWidget {
  final dynamic sensor;
  final List<Map<String, dynamic>> collectedItems;
  final bool isCompleted;
  final bool isReady;
  final bool isInBounds;
  final VoidCallback onExecuteTask;
  final Function(Map<String, dynamic>) onDeleteItem;
  final Function(String) onOpenPreview;
  final IconData Function(String) getSensorIcon;

  const SensorTaskCard({
    Key? key,
    required this.sensor,
    required this.collectedItems,
    required this.isCompleted,
    required this.isReady,
    required this.isInBounds,
    required this.onExecuteTask,
    required this.onDeleteItem,
    required this.onOpenPreview,
    required this.getSensorIcon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final name = sensor['name'] ?? 'sensore';
    final instruction = sensor['instruction'] ?? 'No instruction';
    final timeInterval = sensor['timeInterval'] ?? 0;
    final spaceInterval = sensor['spaceInterval'] ?? 0;
    final maxReadings = sensor['maxReadings'] ?? 1;

    final int collectedCount = collectedItems.length;

    String timeConstraint = timeInterval > 0 ? "⏱ ${timeInterval}s  " : "";
    String spaceConstraint = spaceInterval > 0 ? "📏 ${spaceInterval}m" : "";

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isCompleted ? Colors.green : Colors.grey.shade300, width: isCompleted ? 2 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(getSensorIcon(name), size: 28, color: isCompleted ? Colors.green : Colors.blue[700]),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      if (timeConstraint.isNotEmpty || spaceConstraint.isNotEmpty)
                        Text("Constraints: $timeConstraint$spaceConstraint", style: TextStyle(fontSize: 12, color: Colors.red[700])),
                    ],
                  ),
                ),
                Text(
                  "$collectedCount / $maxReadings",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isCompleted ? Colors.green : Colors.grey[700]),
                ),
              ],
            ),
            if (instruction.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(instruction, style: TextStyle(color: Colors.grey[800], fontStyle: FontStyle.italic)),
            ],
            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: (isCompleted || !isReady || !isInBounds) ? null : onExecuteTask,
              icon: Icon(
                isCompleted
                    ? Icons.check
                    : (!isReady
                    ? Icons.hourglass_bottom
                    : (!isInBounds ? Icons.location_off : Icons.add_circle_outline)),
              ),
              label: Text(
                  isCompleted
                      ? "Completed"
                      : (!isReady
                      ? "Waiting for constraints..."
                      : (!isInBounds ? "Out of Bounds" : "Collect Data"))
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 45),
                backgroundColor: !isInBounds ? Colors.grey : (isCompleted ? Colors.green : Colors.blue[700]),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey[300],
                disabledForegroundColor: Colors.grey[600],
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),

            if (collectedItems.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              const Text("Acquired data:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 8),
              ...collectedItems.map((item) {
                DateTime dt = DateTime.parse(item['timestamp']);
                String ora = "${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}:${dt.second.toString().padLeft(2,'0')}";
                String payloadPath = item['payload'] ?? '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.insert_drive_file, color: Colors.blue[400]),
                    title: Text(payloadPath.split('/').last, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text("Time: $ora", style: const TextStyle(fontSize: 12)),
                    onTap: () => onOpenPreview(payloadPath),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => onDeleteItem(item),
                      tooltip: "Delete data",
                    ),
                  ),
                );
              }).toList(),
            ]
          ],
        ),
      ),
    );
  }
}