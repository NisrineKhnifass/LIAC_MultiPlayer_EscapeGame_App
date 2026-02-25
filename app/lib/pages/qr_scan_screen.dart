import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/question.dart';
import '../services/JsonService.dart';
import 'question_screen.dart';
import '../services/team_service.dart';

class QrScanScreen extends StatefulWidget {
  final List<Question> questions;
  final String? teamPin;
  const QrScanScreen({
    super.key, 
    required this.questions,
    this.teamPin,
  });  

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool scanned = false;
  String? currentTeamPin;

  @override
  void initState() {
    super.initState();
    currentTeamPin = widget.teamPin;
  }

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
      appBar: AppBar(title: const Text("Scanner le QR Code")),
      body: MobileScanner(
        onDetect: (capture) async {
          if (scanned) return;
          if (capture.barcodes.isEmpty) return;

          final barcode = capture.barcodes.first.displayValue;
          if (barcode == null || barcode.isEmpty) return;

          setState(() => scanned = true);

          try {
            final questions = await JsonService.getQuestions();

            final question = questions.firstWhere(
              (q) {
                final qrId = barcode.trim().replaceAll('QUESTION:', '').trim();
                return q.id.trim() == qrId;
              },
            );

            // NOUVEAU : récupérer le PIN avant de naviguer
            final teamPin = await _getTeamPin();
            
            if (teamPin == null) {
              debugPrint("⚠️ Attention: Pas de PIN d'équipe trouvé");
              // Option : rediriger vers écran de connexion ?
            }

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => QuestionScreen(
                  question: question,
                  allQuestions: questions,
                  teamPin: teamPin ?? '', // NOUVEAU : passer le PIN (vide si null)
                ),
              ),
            );
          } catch (e) {
            debugPrint("ERREUR SCAN = $e");

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('QR Code non reconnu'),
                backgroundColor: Colors.red,
              ),
            );

            setState(() => scanned = false);
          }
        },
      ),
    );
  }
}