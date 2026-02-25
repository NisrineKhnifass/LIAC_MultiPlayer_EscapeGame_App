import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/question.dart';
import '../services/JsonService.dart';
import 'question_screen.dart';

class QrScanScreen extends StatefulWidget {
  final List<Question> questions;
  const QrScanScreen({super.key, required this.questions});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool scanned = false;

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

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => QuestionScreen(
                  question: question,
                  allQuestions: questions,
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