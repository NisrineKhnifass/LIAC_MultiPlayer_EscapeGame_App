import 'package:flutter/material.dart';
import '../models/question.dart';
import 'add_question_page.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Questions')),
      body: _questions.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Aucune question'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _ajouterQuestion,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter une question'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: _ajouterQuestion,
                    icon: const Icon(Icons.add),
                    label: Text('Ajouter une question (${_questions.length})'),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _questions.length,
                    padding: const EdgeInsets.all(16),
                    itemBuilder: (context, index) {
                      final q = _questions[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: ExpansionTile(
                          title: Text('${q.id}: ${q.enonce}'),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Choix:', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ...q.choix.asMap().entries.map((e) => Text(
                                    '${e.key + 1}. ${e.value} ${e.key == q.bonneReponse ? "✓" : ""}',
                                  )),
                                  const SizedBox(height: 8),
                                  Text('Indice: ${q.indice}', style: const TextStyle(fontStyle: FontStyle.italic)),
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