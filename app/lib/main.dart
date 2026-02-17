import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'models/question.dart';
import 'services/JsonService.dart';
import 'pages/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LIAC',
      theme: ThemeData(primarySwatch: Colors.blue),
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(), 
    );
  }
}

// ----------- HomeScreen -----------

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
    JsonService.getQuestions().then((q) {
      setState(() => questions = q);
    }).catchError((e) {
      print("Erreur chargement questions : $e");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 5,
                color: Colors.blueGrey[50],
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    "Contexte\n\n"
                    "Hier soir, le projet a crashé et le code a été corrompu.\n"
                    "Un développeur est malheureusement décédé (paix à son code)...\n\n"
                    "Quatre membres de l'équipe étaient encore connectés après minuit.\n\n"
                    "Votre mission :\n"
                    "- Scanner les QR Codes disséminés dans le jeu.\n"
                    "- Répondre aux énigmes et questions qui apparaissent.\n"
                    "- Collecter les indices pour découvrir qui est le coupable.\n\n"
                    "Faites preuve d'observation et de logique, chaque indice compte !\n"
                    "Bonne chance, détective !",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 18,
                      color: Colors.black87,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 50),
                  backgroundColor: Colors.grey[300],
                ),
                child: const Text(
                  "Commencer l'enquête",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QrScanScreen(questions: questions),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

// ----------- QrScanScreen -----------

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

          print("QR SCANNÉ = $barcode");

          try {
            final questions = await JsonService.getQuestions();

            for (var q in questions) {
              print("QUESTION SERVEUR = ${q.id}");
            }

            final question = questions.firstWhere(
              (q) {
                // Extrait "Q9" depuis "QUESTION:Q9"
                final qrId = barcode.trim()
                    .replaceAll('QUESTION:', '')
                    .trim();
                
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
            print("ERREUR SCAN = $e");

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

// ----------- QuestionScreen -----------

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
        content: isLastQuestion
            ? const Text("Vous avez terminé l'Escape Game avec succès ! 🎉")
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Texte de l'indice
                        if (widget.question.typeIndice != IndiceType.image && 
                            widget.question.hint != null)
                          Text(
                            widget.question.hint!,
                            style: const TextStyle(fontSize: 16),
                          ),
                        
                        // ⬇️ MODIFIÉ : Image de l'indice depuis URL Cloudinary
                        if (widget.question.typeIndice != IndiceType.texte) ...[
                          if (widget.question.typeIndice == IndiceType.texteEtImage)
                            const SizedBox(height: 12),
                          if (widget.question.hintImageUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                widget.question.hintImageUrl!,
                                height: 150,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    height: 150,
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    height: 150,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.error, color: Colors.red),
                                        SizedBox(height: 4),
                                        Text('Erreur de chargement',
                                          style: TextStyle(color: Colors.red, fontSize: 12)),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            )
                          else
                            Container(
                              height: 150,
                              child: Center(
                                child: Text('Image non disponible',
                                  style: TextStyle(color: Colors.grey)),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (isLastQuestion) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              } else {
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

  // ⬇️ MODIFIÉ : Affichage question depuis URL Cloudinary uniquement
  Widget _buildQuestionContent() {
    switch (widget.question.typeQuestion) {
      case QuestionType.texte:
        return Text(
          widget.question.text ?? '',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        );
      
      case QuestionType.image:
        if (widget.question.textImageUrl != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              widget.question.textImageUrl!,
              height: 200,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 200,
                  color: Colors.grey[200],
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 48),
                      SizedBox(height: 8),
                      Text('Erreur de chargement',
                        style: TextStyle(color: Colors.red)),
                    ],
                  ),
                );
              },
            ),
          );
        }
        return const Text('Image non disponible');
      
      case QuestionType.texteEtImage:
        return Column(
          children: [
            if (widget.question.text != null)
              Text(
                widget.question.text!,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 16),
            if (widget.question.textImageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.question.textImageUrl!,
                  height: 200,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error, color: Colors.red),
                            SizedBox(height: 4),
                            Text('Erreur de chargement'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                height: 200,
                color: Colors.grey[200],
                child: Center(
                  child: Text('Image non disponible',
                    style: TextStyle(color: Colors.grey)),
                ),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Énigme"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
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
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildQuestionContent(),
              ),
            ),
            const SizedBox(height: 30),
            ...List.generate(widget.question.choices.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RadioListTile<int>(
                  title: Text(widget.question.choices[index]),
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