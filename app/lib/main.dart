import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'models/question.dart';
import 'services/JsonService.dart';
import 'pages/splash_screen.dart';
import 'dart:typed_data';
import 'dart:io';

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
            // Utiliser les questions passées en paramètre plutôt que de recharger
            final question = widget.questions.firstWhere(
              (q) => q.id.trim() == barcode.trim(),
            );

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => QuestionScreen(
                  question: question,
                  allQuestions: widget.questions,
                ),
              ),
            );
          } catch (e) {
            print("ERREUR SCAN = $e");

            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('QR Code non reconnu'),
                  backgroundColor: Colors.red,
                ),
              );
            }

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
  @override
  
  void initState() {
    super.initState();
    // Forcer le rechargement des images au cas où
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {});
    });
  }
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

  Widget _buildQuestionContent() {
    switch (widget.question.typeQuestion) {
      case QuestionType.image:
        return Column(
          children: [
            if (widget.question.hasTextImage)
              Container(
                height: 250,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImage(
                    imageFile: widget.question.textImage,
                    imageBytes: widget.question.textImageBytes,
                  ),
                ),
              ),
            const Text(
              "Observez l'image ci-dessus",
              style: TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
          ],
        );
      
      case QuestionType.texteEtImage:
        return Column(
          children: [
            Text(
              widget.question.enonceTexte ?? '',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            if (widget.question.hasTextImage) ...[
              const SizedBox(height: 16),
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImage(
                    imageFile: widget.question.textImage,
                    imageBytes: widget.question.textImageBytes,
                  ),
                ),
              ),
            ],
          ],
        );
      
      case QuestionType.texte:
      default:
        return Text(
          widget.question.text ?? '',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        );
    }
  }
  Widget _buildHintContent() {
    switch (widget.question.typeIndice) {
      case IndiceType.image:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "🔍 Indice :",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 12),
            if (widget.question.hasHintImage)
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blue.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImage(
                    imageFile: widget.question.hintImage,
                    imageBytes: widget.question.hintImageBytes,
                  ),
                ),
              ),
          ],
        );
      
      case IndiceType.texteEtImage:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "🔍 Indice :",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 12),
            if (widget.question.hint != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Text(
                  widget.question.hint!,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
            if (widget.question.hasHintImage) ...[
              const SizedBox(height: 16),
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blue.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImage(
                    imageFile: widget.question.hintImage,
                    imageBytes: widget.question.hintImageBytes,
                  ),
                ),
              ),
            ],
          ],
        );
      
      case IndiceType.texte:
      default:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "🔍 Indice :",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Text(
                widget.question.hint ?? 'Aucun indice disponible',
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildImage({File? imageFile, Uint8List? imageBytes}) {
    // Pour le web
    if (kIsWeb) {
      if (imageBytes != null && imageBytes.isNotEmpty) {
        return Image.memory(
          imageBytes,
          fit: BoxFit.contain,
          width: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            print("Erreur chargement image web: $error");
            return Container(
              color: Colors.grey[200],
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image, size: 50, color: Colors.grey[600]),
                    const SizedBox(height: 8),
                    Text('Image non disponible', style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
              ),
            );
          },
        );
      }
    } 
    // Pour mobile/desktop
    else {
      if (imageFile != null) {
        try {
          return Image.file(
            imageFile,
            fit: BoxFit.contain,
            width: double.infinity,
            errorBuilder: (context, error, stackTrace) {
              print("Erreur chargement image file: $error");
              return Container(
                color: Colors.grey[200],
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image, size: 50, color: Colors.grey[600]),
                      const SizedBox(height: 8),
                      Text('Image non disponible', style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                ),
              );
            },
          );
        } catch (e) {
          print("Exception image file: $e");
        }
      }
    }
    
    // Si pas d'image
    return Container(
      color: Colors.grey[200],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image, size: 50, color: Colors.grey[600]),
            const SizedBox(height: 8),
            Text('Aucune image', style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }

  void _showHintAndContinue() {
    final isLastQuestion = widget.question.id == widget.allQuestions.last.id;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(isLastQuestion ? Icons.celebration : Icons.check_circle, 
                 color: isLastQuestion ? Colors.amber : Colors.green, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isLastQuestion ? "🎉 Félicitations !" : "✅ Bonne réponse !",
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: isLastQuestion
              ? const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    "Vous avez terminé l'Escape Game avec succès ! 🎉\n\nBravo détective !",
                    style: TextStyle(fontSize: 16, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                )
              : _buildHintContent(),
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
            child: Text(
              isLastQuestion 
                ? "Retour à l'accueil" 
                : "Scanner le prochain QR Code",
              style: const TextStyle(fontSize: 16),
            ),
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _buildQuestionContent(),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                children: [
                  ...List.generate(widget.question.choices.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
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
                            ? (isCorrect ? Colors.green[50] : Colors.red[50])
                            : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: validated && index == selectedIndex
                                ? (isCorrect ? Colors.green : Colors.red)
                                : Colors.grey[300]!,
                            width: 2,
                          ),
                        ),
                        selected: validated && index == selectedIndex,
                        activeColor: isCorrect ? Colors.green : Colors.red,
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                  if (!validated || !isCorrect)
                    ElevatedButton(
                      onPressed: selectedIndex == null ? null : _validateAnswer,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text("Valider"),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: _showHintAndContinue,
                      icon: const Icon(Icons.lightbulb),
                      label: const Text("Voir l'indice"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}