import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme/app_theme.dart';
import '../services/team_service.dart';
import '../services/game_timer_service.dart';
import '../services/JsonService.dart';
import '../models/question.dart';
import 'qr_scan_screen.dart';

class WaitingScreen extends StatefulWidget {
  final String teamPin;
  final String waitingReason;  // 'no_available_zone' ou 'timeout'
  final int? assignedZone;  // Si une zone est assignée après attente

  const WaitingScreen({
    super.key,
    required this.teamPin,
    required this.waitingReason,
    this.assignedZone,
  });

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> with TickerProviderStateMixin {
  Timer? _pollTimer;
  bool _isWaiting = true;
  int? _assignedZone;
  String? _errorMessage;
  List<Question> _questions = [];

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  static const String baseUrl = 'http://localhost:3000';

  @override
  void initState() {
    super.initState();
    _assignedZone = widget.assignedZone;
    _loadQuestions();

    // Animation de pulsation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    // Mettre le timer en pause
    GameTimerService().pause();

    // Si c'est un timeout, afficher l'erreur et proposer de continuer
    if (widget.waitingReason == 'timeout') {
      setState(() {
        _isWaiting = false;
        _errorMessage = 'Temps limite dépassé';
      });
    } else {
      // Polling pour vérifier si une zone se libère
      _startPolling();
    }
  }

  Future<void> _loadQuestions() async {
    try {
      final questions = await JsonService.getQuestions();
      if (mounted) {
        setState(() => _questions = questions);
      }
    } catch (e) {
      debugPrint('Erreur chargement questions: $e');
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      await _checkTeamStatus();
    });
  }

  Future<void> _checkTeamStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/teams/${widget.teamPin}'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final status = data['status'];
        final currentZone = data['currentZone'];

        if (status == 'active' && currentZone != null) {
          // Une zone s'est libérée !
          _pollTimer?.cancel();
          setState(() {
            _isWaiting = false;
            _assignedZone = currentZone;
          });
          GameTimerService().resume();
        }
      }
    } catch (e) {
      debugPrint('Erreur polling: $e');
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
        builder: (_) => QrScanScreen(
          questions: _questions,
          teamPin: widget.teamPin,
        ),
      ),
    );
  }

  void _returnToHome() {
    GameTimerService().stop();
    Navigator.of(context).popUntil((route) => route.isFirst);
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
            // Icône animée
            if (_isWaiting && _errorMessage == null)
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.warning.withOpacity(0.15),
                    border: Border.all(
                      color: AppColors.warning,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.hourglass_empty,
                    size: 50,
                    color: AppColors.warning,
                  ),
                ),
              ),

            // Icône d'erreur (timeout)
            if (_errorMessage != null)
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.error.withOpacity(0.15),
                  border: Border.all(
                    color: AppColors.error,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.timer_off,
                  size: 50,
                  color: AppColors.error,
                ),
              ),

            // Icône de succès (zone assignée)
            if (!_isWaiting && _errorMessage == null)
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success.withOpacity(0.15),
                  border: Border.all(
                    color: AppColors.success,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.check_circle,
                  size: 50,
                  color: AppColors.success,
                ),
              ),

            const SizedBox(height: 32),

            // Titre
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

            // Message
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Column(
                children: [
                  if (_isWaiting && _errorMessage == null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pause_circle, color: AppColors.warning, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'TIMER EN PAUSE',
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

            // Boutons
            if (_errorMessage != null) ...[
              // Cas timeout
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _returnToHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                  ),
                  child: const Text('RETOUR À L\'ACCUEIL'),
                ),
              ),
            ] else if (!_isWaiting && _assignedZone != null) ...[
              // Zone assignée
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
                    backgroundColor: AppColors.success,
                  ),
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
              // En attente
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

  String _getTitle() {
    if (_errorMessage != null) {
      return 'TEMPS ÉCOULÉ !';
    }
    if (!_isWaiting && _assignedZone != null) {
      return 'ZONE DISPONIBLE !';
    }
    return 'EN ATTENTE...';
  }

  String _getMessage() {
    if (_errorMessage != null) {
      return 'Vous avez dépassé le temps limite dans une zone.\n'
          'Vous avez perdu ! Merci d\'avoir joué.';
    }
    if (!_isWaiting && _assignedZone != null) {
      return 'Une zone s\'est libérée !\n\n'
          'Rendez-vous à la zone $_assignedZone pour scanner le QR code.';
    }
    return 'Toutes les zones sont actuellement occupées.\n\n'
        'Dès qu\'une zone se libère, vous serez averti automatiquement.\n\n'
        '⏱️ Le timer est en pause.';
  }
}