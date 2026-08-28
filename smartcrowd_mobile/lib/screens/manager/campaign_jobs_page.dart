import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/api_service.dart';

class CampaignDetailPage extends StatefulWidget {
  final Map<String, dynamic> campaign; // Riceve l'oggetto campagna completo

  const CampaignDetailPage({super.key, required this.campaign});

  @override
  State createState() => _CampaignDetailPageState();
}

class _CampaignDetailPageState extends State<CampaignDetailPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;

  List<dynamic> _completedJobs = [];
  List<dynamic> _reviewJobs = [];
  List<dynamic> _failedJobs = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchJobs();
  }

  // Chiamata API per ottenere i job di questa specifica campagna
  Future<void> _fetchJobs() async {
    setState(() => _isLoading = true);
    try {
      final campaignId = widget.campaign['_id'] ?? widget.campaign['id'];
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/crowdsourcer/getJobs?campaignId=$campaignId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> jobs = data['jobs'] ?? [];

        List<dynamic> tmpCompl = [];
        List<dynamic> tmpRev = [];
        List<dynamic> tmpFail = [];

        for (var job in jobs) {
          switch (job['status']) {
            case "RATED":
            case "COMPLETED":
              tmpCompl.add(job);
              break;
            case "READY_TO_RATE":
              tmpRev.add(job);
              break;
            case "FAILED":
              tmpFail.add(job);
              break;
          }
        }

        setState(() {
          _completedJobs = tmpCompl;
          _reviewJobs = tmpRev;
          _failedJobs = tmpFail;
          _isLoading = false;
        });
      } else {
        _showError("Failed to load jobs.");
      }
    } catch (e) {
      _showError("Error: $e");
    }
  }

  void _showError(String message) {
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.campaign;
    final sensors = c['sensors'] as List<dynamic>? ?? [];
    final sensorsText = sensors.map((s) => s['name']?.toString() ?? '').join(', ');
    final campaignId = c['_id'] ?? c['id'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(c['title'] ?? 'Campaign Detail'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // INFORMAZIONI GENERALI DELLA CAMPAGNA (Stile simile alla dashboard web del prof)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            color: Colors.grey[100],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Campaign: ${c['title'] ?? ''}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(c['description'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87)),
                const SizedBox(height: 8),
                Text("Sensors: $sensorsText", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                if (c['question'] != null && c['question'].toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text("Question: ${c['question']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
                const SizedBox(height: 4),
                Text("ID: $campaignId", style: const TextStyle(fontSize: 11, color: Colors.grey, fontFamily: 'monospace')),
              ],
            ),
          ),

          // TAB BAR PER LE 3 TIPOLOGIE DI JOB
          Container(
            color: Colors.blue.shade50,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.blue.shade900,
              unselectedLabelColor: Colors.black54,
              indicatorColor: Colors.blue,
              tabs: [
                Tab(text: "Completed (${_completedJobs.length})"),
                Tab(text: "Review (${_reviewJobs.length})"),
                Tab(text: "Failed (${_failedJobs.length})"),
              ],
            ),
          ),

          // CONTENUTO DELLE TAB (LISTA DEI JOB)
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
              controller: _tabController,
              children: [
                _buildJobList(_completedJobs),
                _buildJobList(_reviewJobs),
                _buildJobList(_failedJobs),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobList(List<dynamic> jobs) {
    if (jobs.isEmpty) {
      return const Center(child: Text("No jobs found in this section.", style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: jobs.length,
      itemBuilder: (context, index) {
        final job = jobs[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            title: Text("Worker ID: ${job['workerIDMW'] ?? 'Unknown'}"),
            subtitle: Text("Status: ${job['status']}"),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              onPressed: () {
                // Qui collegheremo il dettaglio dei dati del singolo job che apriremo al click
              },
              child: const Text("show data"),
            ),
          ),
        );
      },
    );
  }
}