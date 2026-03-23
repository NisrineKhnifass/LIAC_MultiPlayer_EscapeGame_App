import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';
import '../services/constants.dart';
import '../services/game_timer_service.dart';
import '../services/json_service.dart';
import '../services/team_service.dart';
import '../theme/app_theme.dart';
import 'qr_scan_screen.dart';
import 'teams_page.dart';

class WaitingScreen extends StatefulWidget {
  final String teamPin;
  final String waitingReason;
  final int? assignedZone;

  const WaitingScreen({
    super.key,
    required this.teamPin,
    required this.waitingReason,
    this.assignedZone,
  });

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen>
    with TickerProviderStateMixin {
  Timer? _pollTimer;
  bool _isWaiting = true;
  int? _assignedZone;
  String? _errorMessage;
  List<Question> _questions = [];

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _assignedZone = widget.assignedZone;
    _loadQuestions();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    GameTimerService().pause();

    if (widget.waitingReason == 'timeout') {
      setState(() {
        _isWaiting = false;
        _errorMessage = 'Temps limite dépassé';
      });
    } else {
      _startPolling();
    }
  }

  Future<void> _loadQuestions() async {
    try {
      final questions = await JsonService.getQuestions();
      if (mounted) setState(() => _questions = questions);
    } catch (e) {
      debugPrint('Erreur chargement questions : $e');
    }
  }

  void _startPolling() {
    _pollTimer =
        Timer.periodic(const Duration(seconds: 3), (_) => _checkTeamStatus());
  }

  Future<void> _checkTeamStatus() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/teams/${widget.teamPin}'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'active' && data['currentZone'] != null) {
          _pollTimer?.cancel();
          setState(() {
            _isWaiting = false;
            _assignedZone = data['currentZone'];
          });
          GameTimerService().resume();
        }
      }
    } catch (e) {
      debugPrint('Erreur vérification statut : $e');
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _navigateToZone() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            QrScanScreen(questions: _questions, teamPin: widget.teamPin),
      ),
    );
  }

  Future<void> _returnToHome() async {
    GameTimerService().stop();
    GameTimerService().reset();
    final team = await TeamService.getCurrentTeam();
    if (team != null) {
      try {
        await http.post(
          Uri.parse('${AppConstants.baseUrl}/teams/${team.teamPin}/abandon'),
          headers: {'Content-Type': 'application/json'},
        );
      } catch (e) {
        debugPrint('Erreur abandon : $e');
      }
    }
    await TeamService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const TeamsPage(),
      ),
      (route) => route.isFirst,
    );
  }

  String _getTitle() {
    if (_errorMessage != null) return 'TEMPS ÉCOULÉ !';
    if (!_isWaiting && _assignedZone != null) return 'ZONE DISPONIBLE !';
    return 'EN ATTENTE...';
  }

  String _getMessage() {
    if (_errorMessage != null) {
      return "Vous avez dépassé le temps limite dans une zone.\n"
          "Vous avez perdu ! Merci d'avoir joué.";
    }
    if (!_isWaiting && _assignedZone != null) {
      return "Une zone s'est libérée !\n\n"
          "Rendez-vous à la zone $_assignedZone pour scanner le QR code.";
    }
    return "Toutes les zones sont actuellement occupées.\n\n"
        "Votre chrono est mis en pause.\n\n"
        "Dès qu'une zone se libère, vous y serez automatiquement assigné.";
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isWaiting && _errorMessage == null)
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.warning.withOpacity(0.15),
                    border: Border.all(color: AppColors.warning, width: 2),
                  ),
                  child: Icon(Icons.hourglass_empty,
                      size: 50, color: AppColors.warning),
                ),
              ),
            if (_errorMessage != null)
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.error.withOpacity(0.15),
                  border: Border.all(color: AppColors.error, width: 2),
                ),
                child:
                    Icon(Icons.timer_off, size: 50, color: AppColors.error),
              ),
            if (!_isWaiting && _errorMessage == null)
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success.withOpacity(0.15),
                  border: Border.all(color: AppColors.success, width: 2),
                ),
                child: Icon(Icons.check_circle,
                    size: 50, color: AppColors.success),
              ),
            const SizedBox(height: 32),
            Text(
              _getTitle(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'BebasNeue',
                fontSize: 32,
                letterSpacing: 2,
                color: _errorMessage != null
                    ? AppColors.error
                    : !_isWaiting
                        ? AppColors.success
                        : AppColors.warning,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface
                    : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? AppColors.darkBorder
                      : AppColors.lightBorder,
                ),
              ),
              child: Column(
                children: [
                  if (_isWaiting && _errorMessage == null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pause_circle,
                            color: AppColors.warning, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'CHRONO EN PAUSE',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    _getMessage(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (_errorMessage != null) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _returnToHome,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error),
                  child: const Text("RETOUR À L'ACCUEIL"),
                ),
              ),
            ] else if (!_isWaiting && _assignedZone != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on, color: AppColors.success),
                    const SizedBox(width: 8),
                    Text(
                      'ZONE $_assignedZone',
                      style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 28,
                        color: AppColors.success,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _navigateToZone,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('ALLER À LA ZONE'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _returnToHome,
                  icon: const Icon(Icons.home),
                  label: const Text('ABANDONNER LA PARTIE'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}