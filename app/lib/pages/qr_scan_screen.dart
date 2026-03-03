import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/question.dart';
import '../services/JsonService.dart';
import '../services/team_service.dart';
import '../theme/app_theme.dart';
import 'question_screen.dart';
import 'waiting_screen.dart';  // ⬅️ NOUVEAU
import '../widgets/timer_overlay.dart';
import 'package:http/http.dart' as http;  // ⬅️ NOUVEAU
import 'dart:convert';  // ⬅️ NOUVEAU

class QrScanScreen extends StatefulWidget {
  final List<Question> questions;
  final String? teamPin;  // ⬅️ Ajouté
  
  const QrScanScreen({
    super.key,
    required this.questions,
    this.teamPin,  // ⬅️ Ajouté
  });

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool scanned = false;
  String? currentTeamPin;  // ⬅️ Ajouté
  bool _isCheckingStatus = false;  // ⬅️ NOUVEAU

  static const String baseUrl = 'http://localhost:3000';  // ⬅️ NOUVEAU

  @override
  void initState() {
    super.initState();
    currentTeamPin = widget.teamPin;  // ⬅️ Ajouté
    _checkTeamStatus();  // ⬅️ NOUVEAU: Vérifier le statut au démarrage
  }

  // ⬇️ NOUVEAU: Vérifier le statut de l'équipe
  Future<void> _checkTeamStatus() async {
    if (_isCheckingStatus) return;

    final teamPin = await _getTeamPin();
    if (teamPin == null) return;

    setState(() => _isCheckingStatus = true);

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/teams/$teamPin'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final status = data['status'];
        final waitingReason = data['waitingReason'];

        // Si l'équipe est en attente à cause d'un timeout
        if (status == 'waiting' && waitingReason == 'timeout') {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => WaitingScreen(
                  teamPin: teamPin,
                  waitingReason: 'timeout',
                ),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Erreur vérification statut: $e');
    } finally {
      if (mounted) {
        setState(() => _isCheckingStatus = false);
      }
    }
  }

  // ⬇️ Ajouté : Récupère le PIN de l'équipe
  Future<String?> _getTeamPin() async {
    if (currentTeamPin != null) return currentTeamPin;

    final team = await TeamService.getCurrentTeam();
    if (team != null) {
      currentTeamPin = team.teamPin;
      return currentTeamPin;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'SCANNER',
          style: TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 22,
            letterSpacing: 4,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),


      body: Stack(
        fit: StackFit.expand,
        children: [
          // Caméra plein écran
          MobileScanner(
            onDetect: (capture) async {
              if (scanned) return;
              if (capture.barcodes.isEmpty) return;

              final barcode = capture.barcodes.first.displayValue;
              if (barcode == null || barcode.isEmpty) return;

              setState(() => scanned = true);

              print("QR SCANNÉ = $barcode");  // Debug

              try {
                final questions = await JsonService.getQuestions();
                
                // Extrait l'ID depuis "QUESTION:Q9"
                final qrId = barcode.trim().replaceAll('QUESTION:', '').trim();
                
                final question = questions.firstWhere((q) {
                  return q.id.trim() == qrId;
                });

                // ⬇️ Ajouté : Récupère le PIN de l'équipe
                final teamPin = await _getTeamPin();
                
                if (teamPin == null) {
                  print("⚠️ Attention: Pas de PIN d'équipe trouvé");
                }

                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuestionScreen(
                      question: question,
                      allQuestions: questions,
                      teamPin: teamPin ?? '',
                    ),
                  ),
                );
              } catch (e) {
                print("ERREUR SCAN = $e");
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('QR Code non reconnu'),
                      backgroundColor: AppColors.error,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
                
                setState(() => scanned = false);
              }
            },
          ),

          // Overlay sombre sur les bords
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.6,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.75),
                ],
              ),
            ),
          ),

          // Cadre de scan
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primary,
                  width: 2,
                ),
              ),
              child: Stack(
                children: [
                  // Coins rouge vif
                  _Corner(top: true, left: true),
                  _Corner(top: true, left: false),
                  _Corner(top: false, left: true),
                  _Corner(top: false, left: false),
                ],
              ),
            ),
          ),

          // Texte bas
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  color: Colors.white.withOpacity(0.6),
                  size: 28,
                ),
                const SizedBox(height: 10),
                Text(
                  'POINTEZ VERS UN QR CODE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.6),
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
          ),
           const TimerOverlay(),
        ],
      ),
    );
  }
}

// Coins décoratifs du cadre
class _Corner extends StatelessWidget {
  final bool top;
  final bool left;
  const _Corner({required this.top, required this.left});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top ? -1 : null,
      bottom: top ? null : -1,
      left: left ? -1 : null,
      right: left ? null : -1,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          border: Border(
            top: top
                ? BorderSide(color: AppColors.primary, width: 4)
                : BorderSide.none,
            bottom: !top
                ? BorderSide(color: AppColors.primary, width: 4)
                : BorderSide.none,
            left: left
                ? BorderSide(color: AppColors.primary, width: 4)
                : BorderSide.none,
            right: !left
                ? BorderSide(color: AppColors.primary, width: 4)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}