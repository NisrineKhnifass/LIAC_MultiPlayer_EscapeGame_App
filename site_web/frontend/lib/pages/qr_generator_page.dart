import 'package:flutter/material.dart';

class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({Key? key}) : super(key: key);

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage> {
  final TextEditingController _controller = TextEditingController();

  void _onGeneratePressed() {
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

    // 👉 ICI, plus tard :
    // appel à PdfQrService.generatePdf(numberOfQuestions);

    _showMessage('Génération demandée pour $numberOfQuestions questions');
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
