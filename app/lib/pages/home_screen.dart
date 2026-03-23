import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/question.dart';
import '../services/json_service.dart';
import '../services/team_service.dart';
import '../services/game_timer_service.dart';
import '../services/constants.dart';
import '../theme/app_theme.dart';
import '../widgets/timer_overlay.dart';
import 'qr_scan_screen.dart';
import 'dashboard_screen.dart';
import 'teams_page.dart';

class HomeScreen extends StatefulWidget {
  final String? teamPin;
  final bool isGuest;

  const HomeScreen({super.key, this.teamPin, this.isGuest = false});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Question> _questions = [];
  bool _isLoading = true;
  int? _startZone;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final questions = await JsonService.getQuestions();
      // Priorité : teamPin passé en paramètre, sinon PIN persisté
      Team? team;
      if (widget.teamPin != null) {
        team = await TeamService.getTeamByPin(widget.teamPin!);
        if (team != null) await TeamService.setCurrentTeam(team);
      }
      team ??= await TeamService.getCurrentTeam();
      setState(() {
        _questions = questions;
        _startZone = team?.currentZone;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur chargement : $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _abandon() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Abandonner la partie ?'),
        content: const Text(
          'Votre progression sera perdue et votre zone sera libérée pour une autre équipe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Abandonner'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Arrêt immédiat du timer côté app
    GameTimerService().stop();
    GameTimerService().reset();

    // Récupère l'équipe (depuis mémoire ou PIN persisté)
    final team = await TeamService.getCurrentTeam();
    if (team != null) {
      try {
        final response = await http.post(
          Uri.parse('${AppConstants.baseUrl}/teams/${team.teamPin}/abandon'),
          headers: {'Content-Type': 'application/json'},
        );
        debugPrint('Abandon: ${response.statusCode}');
      } catch (e) {
        debugPrint('Erreur abandon : $e');
      }
    } else {
      debugPrint('Abandon : équipe introuvable');
    }

    await TeamService.logout();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const TeamsPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bouton abandon en haut à droite
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _abandon,
                      icon: const Icon(Icons.exit_to_app,
                          color: AppColors.error, size: 16),
                      label: const Text(
                        'Abandonner',
                        style: TextStyle(
                            color: AppColors.error, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'MISSION',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "L'enquête\ncommence.",
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  const SizedBox(height: 24),

                  // Zone de départ
                  if (_startZone != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.gold,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '$_startZone',
                                style: const TextStyle(
                                  fontFamily: 'BebasNeue',
                                  fontSize: 26,
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'VOTRE ZONE DE DÉPART',
                                  style: TextStyle(
                                    color: AppColors.goldDark,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rendez-vous en zone $_startZone pour commencer.',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'CONTEXTE',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Hier soir, le projet a crashé et le code a été corrompu. '
                          'Un développeur est malheureusement décédé (paix à son code)...\n\n'
                          "Quatre membres de l'équipe étaient encore connectés après minuit.",
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                        Divider(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'VOTRE MISSION',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MissionItem(
                          icon: Icons.qr_code_scanner,
                          text: 'Scanner les QR Codes disséminés dans le jeu',
                        ),
                        const SizedBox(height: 10),
                        _MissionItem(
                          icon: Icons.psychology,
                          text: 'Répondre aux énigmes et questions',
                        ),
                        const SizedBox(height: 10),
                        _MissionItem(
                          icon: Icons.search,
                          text: 'Collecter les indices pour trouver le coupable',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      QrScanScreen(questions: _questions),
                                ),
                              ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text("COMMENCER L'ENQUÊTE"),
                                SizedBox(width: 10),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DashboardScreen()),
                      ),
                      icon: const Icon(Icons.dashboard_outlined),
                      label: const Text('VOIR LE CLASSEMENT'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const TimerOverlay(),
        ],
      ),
    );
  }
}

class _MissionItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MissionItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}