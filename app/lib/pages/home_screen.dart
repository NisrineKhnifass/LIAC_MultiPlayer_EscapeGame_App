import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';
import '../theme/app_theme.dart';
import '../widgets/timer_overlay.dart';
import 'qr_scan_screen.dart';
import 'dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Question> _questions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    JsonService.getQuestions().then((q) {
      setState(() {
        _questions = q;
        _isLoading = false;
      });
    }).catchError((e) {
      debugPrint("Erreur chargement questions : $e");
      setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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

                  const SizedBox(height: 32),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).brightness ==
                                Brightness.dark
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
                          color: Theme.of(context).brightness ==
                                  Brightness.dark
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
                          text:
                              'Scanner les QR Codes disséminés dans le jeu',
                        ),
                        const SizedBox(height: 10),
                        _MissionItem(
                          icon: Icons.psychology,
                          text:
                              'Répondre aux énigmes et questions',
                        ),
                        const SizedBox(height: 10),
                        _MissionItem(
                          icon: Icons.search,
                          text:
                              'Collecter les indices pour trouver le coupable',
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
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      QrScanScreen(questions: _questions),
                                ),
                              );
                            },
                      child: _isLoading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white),
                            )
                          : const Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Text("COMMENCER L'ENQUÊTE"),
                                SizedBox(width: 10),
                                Icon(Icons.arrow_forward,
                                    size: 18),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const DashboardScreen())),
                      icon: const Icon(Icons.dashboard_outlined),
                      label: const Text('VOIR LE DASHBOARD'),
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

  const _MissionItem({
    required this.icon,
    required this.text,
  });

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
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}
