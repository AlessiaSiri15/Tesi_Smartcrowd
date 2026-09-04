import 'package:flutter/material.dart';
import 'dart:async';
import '../../services/api_service.dart';
import 'campaign_jobs_page.dart';
import 'login_screen.dart';
import 'edit_campagna_dialog.dart';
import 'add_campaign_page.dart';
///rappresenta la schermata principale per la gestione delle campagne (lato manager),
/// offrendo funzionalità di ricerca, aggiornamento in tempo reale, gestione dei badge di stato e timeout della sessione.

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  // Timer di inattività per il logout automatico (20 minuti)
  Timer? _sessionTimer;
  static const int sessionTimeoutMinutes = 20;

  late Future<List<dynamic>> _campaignsFuture;

  @override
  void initState() {
    super.initState();
    _startSessionTimer();
    _loadCampaigns();
  }
  /// Avvia o ricarica l'elenco delle campagne prelevandolo dal server tramite ApiService
  void _loadCampaigns() {
    setState(() {
      _campaignsFuture = ApiService.getCampaigns();
    });
  }
  /// Avvia il timer di sessione, resettandolo o schedulandone la scadenza per inattività
  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer(const Duration(minutes: sessionTimeoutMinutes), _handleSessionTimeout);
  }
  /// Gestisce il timeout della sessione eseguendo il logout forzato e reindirizzando l'utente alla schermata di login
  void _handleSessionTimeout() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Session expired due to inactivity. Please log in again."),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  // Funzione per aprire il dialog di modifica della campagna
  void _apriDialogModifica(Map<String, dynamic> campagna) async {
    final result = await showDialog(
      context: context,
      builder: (context) => EditCampagnaDialog(campagna: campagna),
    );

    // Se la modifica è andata a buon fine (restituisce true), ricarichiamo le campagne dal server
    if (result == true) {
      _loadCampaigns();
    }
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[200],
        appBar: AppBar(
          title: const Text('Campaigns Manager', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadCampaigns, // Pulsante per aggiornare la lista dal server
            ),
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // Barra di ricerca
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search by title, description...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = "";
                      });
                    },
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Lista delle campagne dal server
            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: _campaignsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error loading campaigns: ${snapshot.error}'));
                  }

                  final allCampaigns = snapshot.data ?? [];

                  // Filtraggio basato sulla barra di ricerca
                  final filteredCampaigns = allCampaigns.where((c) {
                    final title = (c['title'] ?? '').toString().toLowerCase();
                    final description = (c['description'] ?? '').toString().toLowerCase();
                    return title.contains(_searchQuery) || description.contains(_searchQuery);
                  }).toList();

                  if (filteredCampaigns.isEmpty) {
                    return const Center(child: Text('No campaigns found on the server.'));
                  }


                  return RefreshIndicator(
                    onRefresh: () async {
                      // Chiamiamo la funzione che ricarica le campagne dal server
                      _loadCampaigns();
                      // Attendiamo che il Future completi per far sparire l'animazione di caricamento
                      await _campaignsFuture;
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      itemCount: filteredCampaigns.length,
                      itemBuilder: (context, index) {
                        final campagna = filteredCampaigns[index];
                        final title = campagna['title'] ?? 'No Title';
                        final description = campagna['description'] ?? '';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12.0),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildCampaignStatusBadge(campagna),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () => _apriDialogModifica(campagna),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CampaignDetailPage(campaign: campagna),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            // 1. Apriamo la pagina di creazione e aspettiamo che l'utente la chiuda
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddCampaignPage()),
            );

            // 2. Se l'utente ha salvato con successo (restituisce true), ricarichiamo la lista dal server
            if (result == true) {
              _loadCampaigns();
            }
          },
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          child: const Icon(Icons.add, size: 28),
        ),
      ),
    );
  }
  // Metodo per calcolare il pallino di stato basato su date e contatori dei job
  Widget _buildCampaignStatusBadge(Map<String, dynamic> campaign) {
    DateTime now = DateTime.now();
    DateTime? begin = campaign['begin'] != null ? DateTime.parse(campaign['begin']) : null;
    DateTime? end = campaign['end'] != null ? DateTime.parse(campaign['end']) : null;

    int totalJobs = campaign['totalJobs'] ?? 0;
    int completedJobs = campaign['completedJobs'] ?? 0;

    Color badgeColor = Colors.grey;
    String statusText = "Unknown";

    // 1. Controlliamo se è scaduta (la data odierna è successiva alla data di fine 'end')
    if (end != null && now.isAfter(end)) {
      badgeColor = Colors.red;
      statusText = "Expired";
    }
    // 2. Controlliamo se è completata (tutti i job previsti sono stati completati, se ce ne sono)
    else if (totalJobs > 0 && completedJobs >= totalJobs) {
      badgeColor = Colors.blue;
      statusText = "Completed";
    }
    // 3. Controlliamo se non è ancora iniziata (la data odierna è precedente a 'begin')
    else if (begin != null && now.isBefore(begin)) {
      badgeColor = Colors.orange;
      statusText = "Upcoming";
    }
    // 4. Altrimenti è considerata Attiva
    else {
      badgeColor = Colors.green;
      statusText = "Active";
    }

    return Tooltip(
        message: statusText,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: badgeColor,
            shape: BoxShape.circle,
          ),
        ),
    );
  }
}