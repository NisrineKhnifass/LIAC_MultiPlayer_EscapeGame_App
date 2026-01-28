import 'package:flutter/material.dart';
import '../models/question.dart';
import 'add_question_page.dart';
import '../services/pdf_single_qr_service.dart';

class QuestionsPage extends StatefulWidget {
  const QuestionsPage({super.key});

  @override
  State<QuestionsPage> createState() => _QuestionsPageState();
}

class _QuestionsPageState extends State<QuestionsPage> {
  List<Question> _questions = [];

  Future<void> _ajouterQuestion() async {
    final result = await Navigator.push<Question>(
      context,
      MaterialPageRoute(builder: (context) => const AddQuestionPage()),
    );

    if (result != null) {
      setState(() {
        _questions.add(result);
      });
    }
  }

  Future<void> _ajouterQuestionEtQr() async {
    final result = await Navigator.push<Question>(
      context,
      MaterialPageRoute(builder: (context) => const AddQuestionPage()),
    );

    if (result != null) {
      setState(() {
        _questions.add(result);
      });
      await exportSingleQrPdf(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des questions'),
        centerTitle: true,
      ),

      body: _questions.isEmpty
          ? Center(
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.help_outline,
                          size: 64,
                          color: Colors.blue,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Aucune question enregistrée',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _ajouterQuestion,
                          icon: const Icon(Icons.save),
                          label: const Text('Enregistrer'),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _ajouterQuestionEtQr,
                          icon: const Icon(Icons.qr_code),
                          label: const Text('Enregistrer + QR'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _ajouterQuestion,
                          icon: const Icon(Icons.save),
                          label: const Text('Enregistrer'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _ajouterQuestionEtQr,
                          icon: const Icon(Icons.qr_code),
                          label: const Text('Enregistrer + QR'),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _questions.length,
                    itemBuilder: (context, index) {
                      final q = _questions[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ExpansionTile(
                          leading: const Icon(Icons.help),
                          title: Text(
                            'Question ${q.id}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(q.enonce),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Choix :',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  ...q.choix.asMap().entries.map(
                                        (e) => Text(
                                          '${e.key + 1}. ${e.value}'
                                          '${e.key == q.bonneReponse ? " ✓" : ""}',
                                        ),
                                      ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Indice : ${q.indice}',
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton.icon(
                                      onPressed: () => exportSingleQrPdf(q),
                                      icon: const Icon(Icons.qr_code),
                                      label: const Text('QR de cette question'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
