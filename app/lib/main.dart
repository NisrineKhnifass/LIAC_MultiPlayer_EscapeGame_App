import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'data/questions_data.dart';
import 'models/question.dart';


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

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("MVP1 - QR Game")),
      body: Center(
        child: ElevatedButton(
          child: const Text("Scanner un QR Code"),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QrScanScreen()),
            );
          },
        ),
      ),
    );
  }
}

// ----------- Écran de scan QR -----------
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});
  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool scanned = false; // flag pour éviter plusieurs scans

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scanner le QR Code")),
      body: MobileScanner(
        onDetect: (capture) {
          if (scanned) return; // ignore si déjà scanné
          final barcodes = capture.barcodes;
          if (barcodes.isEmpty) return;

          final code = barcodes.first.displayValue;
          if (code == null) return;

          final question = questions.firstWhere(
            (q) => q.id == code,
            orElse: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Question inconnue")),
              );
              return questions[0]; // question par défaut si ID inconnu
            },
          );

          setState(() => scanned = true); // marque comme scanné

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => QuestionScreen(question: question),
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
  const QuestionScreen({super.key, required this.question});

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  int? selectedIndex;
  bool validated = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Énigme")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(widget.question.text, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 20),
            ...List.generate(widget.question.choices.length, (index) {
              return RadioListTile<int>(
                title: Text(widget.question.choices[index]),
                value: index,
                groupValue: selectedIndex,
                onChanged: validated ? null : (value) {
                  setState(() => selectedIndex = value);
                },
              );
            }),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: selectedIndex == null
                  ? null
                  : () {
                      setState(() => validated = true);
                      final correct = selectedIndex == widget.question.correctIndex;
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text(correct ? "Bonne réponse 🎉" : "Faux ❌"),
                          content: Text(correct
                              ? "Bien joué !"
                              : "La bonne réponse était : ${widget.question.choices[widget.question.correctIndex]}"),
                        ),
                      );
                    },
              child: const Text("Valider"),
            ),
          ],
        ),
      ),
    );
  }
}
