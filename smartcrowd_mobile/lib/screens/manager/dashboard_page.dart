import 'package:flutter/material.dart';
import 'dart:async';
import '../../services/api_service.dart';
import 'login_screen.dart';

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

  void _loadCampaigns() {
    setState(() {
      _campaignsFuture = ApiService.getCampaigns();
    });
  }

  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer(const Duration(minutes: sessionTimeoutMinutes), _handleSessionTimeout);
  }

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

                  return ListView.builder(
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
                          contentPadding: const EdgeInsets.all(16.0),
                          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.blue),
                          onTap: () {
                            // Qui potrai aprire la pagina di dettaglio o valutazione dei job di questa campagna
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}