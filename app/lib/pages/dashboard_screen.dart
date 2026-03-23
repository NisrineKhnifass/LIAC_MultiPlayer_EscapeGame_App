import 'package:flutter/material.dart';
import 'dart:async';
import '../services/json_service.dart';
import '../services/constants.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> _teams = [];
  List<dynamic> _zonesConfig = []; // zones[i] = teamPin qui l'occupe, ou 0 si libre
  bool _isLoading = true;
  Timer? _refreshTimer;
  Timer? _liveTimer;
  int _totalZones = 10;

  @override
  void initState() {
    super.initState();
    _loadTeams();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadTeams());
    _liveTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        });
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _liveTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await JsonService.getAllTeams();
      final gameStatus = await JsonService.getGameStatus();
      final config = gameStatus['config'] as Map<String, dynamic>?;
      setState(() {
        _teams      = teams.where((t) => t['status'] != 'abandoned').toList();
        _totalZones = config?['totalZones'] ?? 10;
        _zonesConfig = (config?['zones'] as List?) ?? [];
        _isLoading  = false;
      });
    } catch (e) {
      debugPrint('Erreur chargement dashboard: $e');
      setState(() => _isLoading = false);
    }
  }

  int? _getDisplayTimer(dynamic team) {
    final status = (team['status'] ?? 'active') as String;
    if (status == 'completed') {
      final t = team['timerSeconds'];
      return t != null ? (t as num).toInt() : null;
    }
    final startedAt = team['startedAt'] as String?;
    if (startedAt != null) {
      final start = DateTime.tryParse(startedAt);
      if (start != null) return DateTime.now().difference(start).inSeconds;
    }
    final t = team['timerSeconds'];
    return t != null ? (t as num).toInt() : null;
  }

  List<dynamic> _sortedTeams() {
    final sorted = List<dynamic>.from(_teams);
    sorted.sort((a, b) {
      int priority(String s) {
        if (s == 'completed') return 0;
        if (s == 'active' || s == 'playing') return 1;
        return 2;
      }

      final pA = priority(a['status'] ?? 'active');
      final pB = priority(b['status'] ?? 'active');
      if (pA != pB) return pA.compareTo(pB);

      // Pour les équipes terminées : trier par timerSeconds croissant (plus rapide = 1er)
      final statusA = a['status'] ?? '';
      if (statusA == 'completed') {
        final tA = (a['timerSeconds'] as num?)?.toInt() ?? 999999;
        final tB = (b['timerSeconds'] as num?)?.toInt() ?? 999999;
        return tA.compareTo(tB);
      }

      // Pour les équipes en cours : trier par temps écoulé croissant
      final tA = _getDisplayTimer(a) ?? 999999;
      final tB = _getDisplayTimer(b) ?? 999999;
      return tA.compareTo(tB);
    });
    return sorted;
  }

  String _formatTimer(int? seconds) {
    if (seconds == null) return '--:--';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color _teamColor(dynamic team) {
    final status = team['status'] ?? 'active';
    final zone = team['currentZone'] ?? 0;
    if (status == 'completed') return AppColors.success;
    if (zone > 0) return AppColors.warning;
    return Colors.grey.shade400;
  }

  String _statusLabel(dynamic team) {
    final status = team['status'] ?? 'active';
    final zone = team['currentZone'] ?? 0;
    if (status == 'completed') return 'Terminé ✓';
    if (status == 'waiting') return 'En attente…';
    if (zone >= 0) return 'Zone $zone — En cours';
    return 'En attente';
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sortedTeams();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'CLASSEMENT',
          style: TextStyle(fontFamily: 'BebasNeue', letterSpacing: 4),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTeams),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : sorted.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.groups_outlined, size: 60, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text(
                        "Aucune équipe active",
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _buildStatCard('Équipes', '${sorted.length}',
                              Icons.groups, AppColors.primary),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            'En cours',
                            '${sorted.where((t) => t['status'] != 'completed' && t['status'] != 'waiting').length}',
                            Icons.play_circle_outline,
                            AppColors.warning,
                          ),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            'Terminées',
                            '${sorted.where((t) => t['status'] == 'completed').length}',
                            Icons.check_circle_outline,
                            AppColors.success,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: sorted.length,
                        itemBuilder: (context, index) {
                          final team = sorted[index];
                          final color = _teamColor(team);
                          final visitedCount =
                              (team['visitedZones'] as List?)?.length ?? 0;
                          final rank = index + 1;
                          final timer = _getDisplayTimer(team);
                          final isCompleted =
                              (team['status'] ?? '') == 'completed';
                          final timerColor =
                              isCompleted ? AppColors.success : AppColors.primary;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: color.withOpacity(0.4), width: 1.5),
                                ),
                                child: Row(
                                  children: [
                                    _buildRankBadge(rank, color),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            team['teamName'] ?? 'Équipe',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _statusLabel(team),
                                            style: TextStyle(
                                                color: color,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: timerColor.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: isCompleted
                                                ? Border.all(
                                                    color: AppColors.success
                                                        .withOpacity(0.5))
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isCompleted
                                                    ? Icons.flag_rounded
                                                    : Icons.timer_outlined,
                                                size: 13,
                                                color: timerColor,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                _formatTimer(timer),
                                                style: TextStyle(
                                                  color: timerColor,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w900,
                                                  fontFamily: 'BebasNeue',
                                                  letterSpacing: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          '$visitedCount/$_totalZones zones',
                                          style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              _buildTeamPath(team, _zonesConfig),
                              const SizedBox(height: 14),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildRankBadge(int rank, Color teamColor) {
    const rankColors = {
      1: Color(0xFFFFD700),
      2: Color(0xFFC0C0C0),
      3: Color(0xFFCD7F32),
    };
    final badgeColor = rank <= 3 ? rankColors[rank]! : teamColor;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.15),
        shape: BoxShape.circle,
        border: Border.all(color: badgeColor, width: 2),
      ),
      child: Center(
        child: Text(
          '$rank',
          style: TextStyle(
            color: badgeColor,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            fontFamily: 'BebasNeue',
          ),
        ),
      ),
    );
  }

  Widget _buildTeamPath(dynamic team, List<dynamic> zonesConfig) {
    final teamPin     = team['teamPin'] as String?;
    final currentZone = (team['currentZone'] as num?)?.toInt();
    final status      = (team['status'] ?? '') as String;
    final isCompleted = status == 'completed';
    final isWaiting   = status == 'waiting';

    // zonesCompleted = zones dont la question a été répondue (source de vérité)
    final finishedZones = (team['zonesCompleted'] as List?)
            ?.map((z) => (z as num).toInt())
            .toSet() ??
        <int>{};

    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 2),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(_totalZones, (i) {
            final isDone    = finishedZones.contains(i);
            final isCurrent = !isCompleted && !isWaiting && currentZone != null && i == currentZone;

            // Zone occupée par une AUTRE équipe
            final zoneOccupant = i < zonesConfig.length ? zonesConfig[i] : 0;
            final isOccupiedByOther = zoneOccupant != 0
                && zoneOccupant.toString() != teamPin
                && !isDone
                && !isCurrent;

            Color fill;
            Color border;
            Color text;
            String? label;

            if (isDone) {
              // Vert = terminée par cette équipe
              fill   = const Color(0xFFDCFCE7);
              border = AppColors.success;
              text   = AppColors.success;
            } else if (isCurrent) {
              // Orange = en cours pour cette équipe
              fill   = const Color(0xFFFFF7ED);
              border = AppColors.warning;
              text   = AppColors.warning;
              label  = 'En cours';
            } else if (isOccupiedByOther) {
              // Rouge = occupée par une autre équipe
              fill   = const Color(0xFFFEF2F2);
              border = AppColors.error;
              text   = AppColors.error;
              label  = 'Occupée';
            } else {
              // Gris = libre, pas encore visitée
              fill   = Colors.grey.shade100;
              border = Colors.grey.shade300;
              text   = Colors.grey.shade400;
            }

            return Row(
              children: [
                Column(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                        border: Border.all(color: border, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          '$i',
                          style: TextStyle(
                            color: text,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'BebasNeue',
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    if (label != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: TextStyle(
                            fontSize: 9,
                            color: text,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
                if (i < _totalZones - 1)
                  Container(
                      width: 16, height: 1.5, color: border.withOpacity(0.4)),
              ],
            );
          }),
        ),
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
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFamily: 'BebasNeue',
              ),
            ),
            Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}