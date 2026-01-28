import 'package:flutter/material.dart';
import '../services/pdf_qr_service.dart';
import 'add_question_page.dart';
import '../models/question.dart';


class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({Key? key}) : super(key: key);

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage> {
  final TextEditingController _controller = TextEditingController();
  List<Question> _questions = [];

  Future<void> _ajouterQuestion() async {
    final result = await Navigator.push<Question>(
      context,
      MaterialPageRoute(
        builder: (context) => AddQuestionPage(existingQuestions: _questions),
      ),
    );
    
    if (result != null) {
      setState(() {
        _questions.add(result);
      });
    }
  }

  Future<void> _onGeneratePressed() async {
    final String input = _controller.text.trim();

    if (input.isEmpty) {
      _showMessage('Veuillez entrer un nombre');
      return;
    }

    final int? numberOfQuestions = int.tryParse(input);

    if (numberOfQuestions == null || numberOfQuestions <= 0) {
      _showMessage('Veuillez entrer un nombre valide (> 0)');
      return;
    }

    await exportQrPdf(numberOfQuestions);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('Génération des QR codes'),
      centerTitle: true,
    ),
    body: Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Icône
                  const Icon(
                    Icons.qr_code_2,
                    size: 72,
                    color: Colors.blue,
                  ),

                  const SizedBox(height: 16),

                  // Titre
                  const Text(
                    'Gestion des QR codes',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Description
                  const Text(
                    'Ajoutez des questions puis générez les QR codes associés.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 32),

                  // Bouton ajouter question
                  ElevatedButton.icon(
                    onPressed: _ajouterQuestion,
                    icon: const Icon(Icons.add),
                    label: Text(
                      'Ajouter une question (${_questions.length})',
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Label
                  const Text(
                    'Nombre de questions à inclure',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Champ texte
                  TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Ex : 10',
                      prefixIcon: const Icon(Icons.numbers),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Bouton générer
                  ElevatedButton.icon(
                    onPressed: _onGeneratePressed,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Générer les QR codes (PDF)'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

}