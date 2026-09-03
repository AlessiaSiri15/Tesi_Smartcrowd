import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'job_data_dialog.dart';
import 'job_rate_dialog.dart';

/// rappresenta la schermata di dettaglio di una campagna (lato manager),
/// organizzata con schede (Tab) per suddividere i job in base al loro stato: Completed, Review e Failed.
///
class CampaignDetailPage extends StatefulWidget {
  final Map<String, dynamic> campaign;

  const CampaignDetailPage({super.key, required this.campaign});

  @override
  State<CampaignDetailPage> createState() => _CampaignDetailPageState();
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
    // Inizializza il TabController per gestire le 3 tab dei job
    _tabController = TabController(length: 3, vsync: this);
    _fetchJobs();
  }

  Future<void> _fetchJobs() async {
    setState(() => _isLoading = true);

    // Ricaviamo l'ID della campagna (supporta sia '_id' di MongoDB che 'id')
    final campaignId = widget.campaign['_id'] ?? widget.campaign['id'];

    final result = await ApiService.getJobs(campaignId);

    if (!mounted) return;

    final List<dynamic> jobs = result['jobs'] ?? [];

    List<dynamic> tmpCompl = [];
    List<dynamic> tmpRev = [];
    List<dynamic> tmpFail = [];

// Categorizzazione dei job in base al loro stato corrente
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
          // INFORMAZIONI GENERALI DELLA CAMPAGNA (Stile web del professore)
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

          // CONTENUTO DELLE TAB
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

        // Calcoliamo la data limite di valutazione (7 giorni dalla creazione)
        String rateBeforeStr = "";
        if (job['createdAt'] != null) {
          try {
            DateTime createdAt = DateTime.parse(job['createdAt']);
            DateTime rateBefore = createdAt.add(const Duration(days: 7));
            rateBeforeStr = "${rateBefore.day.toString().padLeft(2, '0')}/${rateBefore.month.toString().padLeft(2, '0')}/${rateBefore.year}, ${rateBefore.hour.toString().padLeft(2, '0')}:${rateBefore.minute.toString().padLeft(2, '0')}:${rateBefore.second.toString().padLeft(2, '0')}";
          } catch (_) {}
        }

        return Card(
          elevation: 4,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Informazioni a sinistra
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Worker ID: ${job['workerIDMW'] ?? job['workerId'] ?? 'Unknown'}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (job['status'] == "READY_TO_RATE" && rateBeforeStr.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          "Rate before: $rateBeforeStr",
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                      if (job['status'] == "FAILED" && job['failReason'] != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          "Fail Reason: ${job['failReason']}",
                          style: const TextStyle(color: Colors.red, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Pulsanti a destra
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => JobDataDialog(
                            job: job,
                            campaign: widget.campaign,
                          ),
                        );
                      },
                      child: const Text("SHOW DATA", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    if (job['status'] == "READY_TO_RATE") ...[
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => JobRateDialog(
                              job: job,
                              onRated: () => _fetchJobs(), // Ricarica i job dopo la valutazione
                            ),
                          );
                        },
                        child: const Text("RATE", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}