import 'package:flutter/material.dart';
import '../models/question.dart';

class QuestionsListPage extends StatelessWidget {
  final List<Question> questions;

  const QuestionsListPage({super.key, required this.questions});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Questions (${questions.length})'),
      ),
      body: questions.isEmpty
          ? const Center(child: Text('Aucune question'))
          : ListView.builder(
              itemCount: questions.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final q = questions[index];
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
    );
  }
}