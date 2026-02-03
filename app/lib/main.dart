import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:mobile_scanner/mobile_scanner.dart';
import 'data/question_data.dart';
import 'models/question.dart';
import 'services/QuestionLoader.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Escape Game QR',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Question> questions = [];

  @override
  void initState() {
    super.initState();
    QuestionLoader.load().then((q) {
      setState(() => questions = q);
    }).catchError((e) {
      print("Erreur chargement questions : $e");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Escape Game QR")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code_scanner, size: 120, color: Colors.blue),
            const SizedBox(height: 30),
            const Text(
              "Escape Game",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                "Scannez le QR Code pour commencer votre aventure !",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 50),
            ElevatedButton.icon(
              icon: const Icon(Icons.qr_code_scanner, size: 30),
              label: const Text("Scanner un QR Code"),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                textStyle: const TextStyle(fontSize: 20),
              ),
              onPressed: questions.isEmpty
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QrScanScreen(questions: questions),
                        ),
                      );
                    },
            ),
          ],
        ),
      ),
    );
  }
}

// ----------- Écran de scan QR -----------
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
        onDetect: (capture) {
          if (scanned) return;
          final barcode = capture.barcodes.first.displayValue;
          if (barcode == null) return;

          // Cherche la question correspondant au QR code
          Question? question;
          try {
            question = widget.questions.firstWhere((q) => q.id == barcode);
          } catch (e) {
            // QR code non trouvé
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('QR Code non reconnu !'),
                backgroundColor: Colors.red,
              ),
            );
            setState(() => scanned = false);
            return;
          }

          setState(() => scanned = true);

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => QuestionScreen(
                question: question!,
                allQuestions: widget.questions,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ----------- Écran question -----------
class QuestionScreen extends StatefulWidget {
  final Question question;
  final List<Question> allQuestions;

  const QuestionScreen({
    super.key,
    required this.question,
    required this.allQuestions,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  int? selectedIndex;
  bool validated = false;
  bool isCorrect = false;

  void _validateAnswer() {
    if (selectedIndex == null) return;

    setState(() {
      validated = true;
      isCorrect = selectedIndex == widget.question.correctIndex;
    });

    if (!isCorrect) {
      // ❌ Mauvaise réponse
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("❌ Mauvaise réponse"),
          content: Text(
            "La bonne réponse était : ${widget.question.choices[widget.question.correctIndex]}\n\nRéessayez !",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  validated = false;
                  selectedIndex = null;
                });
              },
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
  }

  void _showHintAndContinue() {
    // Vérifier si c'est la dernière question
    final isLastQuestion = widget.question.id == widget.allQuestions.last.id;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 30),
            const SizedBox(width: 10),
            Text(isLastQuestion ? "🎉 Félicitations !" : "✅ Bonne réponse !"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isLastQuestion) ...[
              const Text(
                "Indice :",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue),
                ),
                child: Text(
                  widget.question.hint,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ] else ...[
              const Text(
                "Vous avez terminé l'Escape Game avec succès ! 🎉",
                style: TextStyle(fontSize: 16),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Ferme le dialogue
              if (isLastQuestion) {
                // Retour à l'écran d'accueil
                Navigator.of(context).popUntil((route) => route.isFirst);
              } else {
                // Retour au scanner pour la question suivante
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QrScanScreen(questions: widget.allQuestions),
                  ),
                );
              }
            },
            child: Text(isLastQuestion ? "Retour à l'accueil" : "Scanner le prochain QR Code"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Énigme"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Retour au scanner
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => QrScanScreen(questions: widget.allQuestions),
              ),
            );
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Question
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  widget.question.text,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Choix de réponses
            ...List.generate(widget.question.choices.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RadioListTile<int>(
                  title: Text(
                    widget.question.choices[index],
                    style: const TextStyle(fontSize: 16),
                  ),
                  value: index,
                  groupValue: selectedIndex,
                  onChanged: validated
                      ? null
                      : (value) {
                          setState(() => selectedIndex = value);
                        },
                  tileColor: validated && index == selectedIndex
                      ? (isCorrect ? Colors.green[100] : Colors.red[100])
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: validated && index == selectedIndex
                          ? (isCorrect ? Colors.green : Colors.red)
                          : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                ),
              );
            }),

            const Spacer(),

            // Bouton Valider ou Continuer
            if (!validated || !isCorrect)
              ElevatedButton(
                onPressed: selectedIndex == null ? null : _validateAnswer,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 18),
                ),
                child: const Text("Valider"),
              )
            else
              ElevatedButton.icon(
                onPressed: _showHintAndContinue,
                icon: const Icon(Icons.arrow_forward),
                label: const Text("Voir l'indice"),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 18),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}