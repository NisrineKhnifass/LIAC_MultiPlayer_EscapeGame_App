import 'package:flutter/material.dart';
import 'dart:async';
import '../services/JsonService.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> _teams = [];
  bool _isLoading = true;
  Timer? _refreshTimer;
  int _totalZones = 10;  // ⬅️ MODIFIÉ : 10 par défaut (correspond au backend)

  @override
  void initState() {
    super.initState();
    _loadTeams();
    // Refresh auto toutes les 10 secondes
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadTeams());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await JsonService.getAllTeams();
      final gameStatus = await JsonService.getGameStatus();
      final config = gameStatus['config'] as Map<String, dynamic>?;

      setState(() {
        _teams = teams;
        _totalZones = config?['totalZones'] ?? 10;  // ⬅️ MODIFIÉ : récupère depuis backend
        _isLoading = false;
      });
      
      print('✅ Dashboard: ${_teams.length} équipes, $_totalZones zones');  // Debug
    } catch (e) {
      print('❌ Erreur chargement dashboard: $e');
      setState(() => _isLoading = false);
    }
  }

  Color _getZoneColor(dynamic team) {
    final statut = team['status'] ?? 'active';  // ⬅️ FIX : 'status' pas 'statut'
    final zone = team['currentZone'] ?? 0;  // ⬅️ FIX : 'currentZone' pas 'zone'
    if (statut == 'completed') return AppColors.success;  // ⬅️ FIX : 'completed' pas 'termine'
    if (zone > 0) return AppColors.warning;
    return Colors.grey.shade400;
  }

  String _getStatutLabel(dynamic team) {
    final zone = team['currentZone'] ?? 0;  // ⬅️ FIX
    final statut = team['status'] ?? 'active';  // ⬅️ FIX
    if (statut == 'completed') return 'Terminé ✓';  // ⬅️ FIX
    if (zone >= 0) return 'Zone $zone — En cours';  // ⬅️ FIX : >= 0 (zone 0 est valide)
    return 'En attente';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('DASHBOARD', style: TextStyle(fontFamily: 'BebasNeue', letterSpacing: 4)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTeams),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _teams.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.groups_outlined, size: 60, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text('Aucune équipe active',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Stats globales
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _buildStatCard('Équipes', '${_teams.length}', Icons.groups, AppColors.primary),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            'En cours',
                            '${_teams.where((t) => (t['currentZone'] ?? 0) >= 0 && t['status'] != 'completed').length}',
                            Icons.play_circle_outline,
                            AppColors.warning,
                          ),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            'Terminées',
                            '${_teams.where((t) => t['status'] == 'completed').length}',
                            Icons.check_circle_outline,
                            AppColors.success,
                          ),
                        ],
                      ),
                    ),

                    // Carte du parcours (schématique)
                    _buildParcours(),

                    const SizedBox(height: 8),

                    // Liste équipes
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _teams.length,
                        itemBuilder: (context, index) {
                          final team = _teams[index];
                          final color = _getZoneColor(team);
                          final visitedZones = (team['visitedZones'] as List?)?.length ?? 0;  // ⬅️ FIX

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: color.withOpacity(0.4),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Avatar zone
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${team['currentZone'] ?? 0}',  // ⬅️ FIX
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        fontFamily: 'BebasNeue',
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                // Infos
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        team['teamName'] ?? 'Équipe',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _getStatutLabel(team),
                                        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                                // Zones visitées badge
                                Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '$visitedZones/$_totalZones zones',  // ⬅️ FIX
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${team['members'] ?? 1} membre${(team['members'] ?? 1) > 1 ? 's' : ''}',
                                      style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900, fontFamily: 'BebasNeue')),
            Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildParcours() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('PARCOURS', style: TextStyle(fontFamily: 'BebasNeue', letterSpacing: 3, fontSize: 14, color: AppColors.primary)),
                Text('$_totalZones zones', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),  // ⬅️ AJOUTÉ
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_totalZones, (i) {  // ⬅️ FIX : utilise _totalZones au lieu de maxZone
                  final zone = i;  // ⬅️ FIX : zone commence à 0
                  final teamsHere = _teams.where((t) => (t['currentZone'] ?? -1) == zone).length;
                  final teamsPast = _teams.where((t) => (t['visitedZones'] as List?)?.contains(zone) == true).length;

                  Color zoneColor;
                  if (teamsPast > 0 && teamsHere == 0) zoneColor = AppColors.success;
                  else if (teamsHere > 0) zoneColor = AppColors.warning;
                  else zoneColor = Colors.grey.shade300;

                  return Row(
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: zoneColor.withOpacity(0.15),
                              shape: BoxShape.circle,
                              border: Border.all(color: zoneColor, width: 2),
                            ),
                            child: Center(
                              child: Text('$zone',
                                style: TextStyle(color: zoneColor, fontWeight: FontWeight.w900, fontFamily: 'BebasNeue', fontSize: 18)),
                            ),
                          ),
                          if (teamsHere > 0) ...[
                            const SizedBox(height: 4),
                            Text('$teamsHere 👤', style: TextStyle(fontSize: 11, color: AppColors.warning)),
                          ],
                        ],
                      ),
                      if (i < _totalZones - 1)  // ⬅️ FIX
                        Container(width: 24, height: 2, color: zoneColor.withOpacity(0.4)),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildLegend(AppColors.success, 'Franchie'),
                const SizedBox(width: 16),
                _buildLegend(AppColors.warning, 'En cours'),
                const SizedBox(width: 16),
                _buildLegend(Colors.grey.shade400, 'Non atteinte'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }
}