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
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ElevatedButton.icon(
              onPressed: _ajouterQuestion,
              icon: const Icon(Icons.add),
              label: Text('Ajouter une question (${_questions.length})'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Nombre de questions',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Ex : 10',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _onGeneratePressed,
              child: const Text('Générer les QR codes'),
            ),
          ],
        ),
      ),
    );
  }
}