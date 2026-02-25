import 'package:flutter/material.dart';
import '../models/question.dart';
import 'qr_scan_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class QuestionScreen extends StatefulWidget {
  final Question question;
  final List<Question> allQuestions;
  final String teamPin;

  const QuestionScreen({
    super.key,
    required this.question,
    required this.allQuestions,
    required this.teamPin,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  int? selectedIndex;
  bool validated = false;
  bool isCorrect = false;

  int? nextZone;
  bool isGameCompleted = false;
  String? completionMessage;


  void _validateAnswer() async { // MODIFIÉ : devient async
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
    } else {
      //Appel API pour compléter la question
      try {
        final response = await http.patch(
          Uri.parse('http://localhost:3000/teams/${widget.teamPin}/complete-question'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'questionId': widget.question.id}),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          setState(() {
            nextZone = data['nextZone'];
            isGameCompleted = data['completed'] ?? false;
            completionMessage = data['message'];
          });
        }
      } catch (e) {
        print('Erreur API: $e');
      }
      
      // On appelle showHintAndContinue APRÈS avoir reçu les données
      _showHintAndContinue();
    }
  }

  void _showHintAndContinue() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 30),
            const SizedBox(width: 10),
            Text(isGameCompleted ? "🎉 Félicitations !" : "✅ Bonne réponse !"),
          ],
        ),
        content: isGameCompleted // MODIFIÉ : utilise isGameCompleted au lieu de isLastQuestion
            ? const Text("Vous avez terminé l'Escape Game avec succès ! 🎉")
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // NOUVEAU : Afficher la prochaine zone en premier
                  if (nextZone != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.navigation, color: Colors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "➡️ Direction la zone $nextZone",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  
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
                        if (widget.question.typeIndice != IndiceType.image &&
                            widget.question.hint != null)
                          Text(
                            widget.question.hint!,
                            style: const TextStyle(fontSize: 16),
                          ),
                        if (widget.question.typeIndice != IndiceType.texte) ...[
                          if (widget.question.typeIndice ==
                              IndiceType.texteEtImage)
                            const SizedBox(height: 12),
                          if (widget.question.hintImageUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                widget.question.hintImageUrl!,
                                height: 150,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const SizedBox(
                                    height: 150,
                                    child: Center(
                                        child: CircularProgressIndicator()),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return const SizedBox(
                                    height: 150,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.error, color: Colors.red),
                                        SizedBox(height: 4),
                                        Text('Erreur de chargement',
                                            style: TextStyle(
                                                color: Colors.red,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            )
                          else
                            const SizedBox(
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
              if (isGameCompleted) { // MODIFIÉ : utilise isGameCompleted
                Navigator.of(context).popUntil((route) => route.isFirst);
              } else {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QrScanScreen(
                      questions: widget.allQuestions,
                      // Note: Il faudra aussi passer teamPin à QrScanScreen
                    ),
                  ),
                );
              }
            },
            child: Text(isGameCompleted
                ? "Retour à l'accueil"
                : "Scanner le prochain QR Code"),
          ),
        ],
      ),
    );
  }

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
                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 200,
                  color: Colors.grey[200],
                  child: const Column(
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
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
                    return const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: const Center(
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
                child: const Center(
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