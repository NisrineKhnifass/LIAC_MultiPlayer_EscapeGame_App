import 'package:flutter/material.dart';
import '../models/question.dart';
import 'add_question_page.dart';
import '../services/pdf_single_qr_service.dart';
import 'questions_list_page.dart';
import '../services/json_service.dart';

class QuestionsPage extends StatefulWidget {
  const QuestionsPage({super.key});

  @override
  State<QuestionsPage> createState() => _QuestionsPageState();
}

class _QuestionsPageState extends State<QuestionsPage> {
  List<Question> _questions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);
    try {
      final questions = await JsonService.getQuestions();
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur chargement : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _ajouterQuestion() async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const AddQuestionPage()),
    );

    if (success == true) {
      _loadQuestions(); // Recharger depuis serveur
    }
  }

  Future<void> _ajouterQuestionEtQr() async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const AddQuestionPage()),
    );

    if (success == true) {
      await _loadQuestions(); // Recharger d'abord
      
      // Générer QR pour la dernière question ajoutée
      if (_questions.isNotEmpty) {
        final lastQuestion = _questions.last;
        await exportSingleQrPdf(lastQuestion);
      }
    }
  }

  Future<void> _voirToutesLesQuestions() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const QuestionsListPage()),
    );
    // Recharger au retour (en cas de suppression)
    _loadQuestions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des questions'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _loadQuestions,
          ),
          IconButton(
            icon: const Icon(Icons.list),
            tooltip: 'Voir toutes les questions',
            onPressed: _voirToutesLesQuestions,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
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
                              icon: const Icon(Icons.add),
                              label: const Text('Ajouter une question'),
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
                              icon: const Icon(Icons.add),
                              label: const Text('Ajouter'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _ajouterQuestionEtQr,
                              icon: const Icon(Icons.qr_code),
                              label: const Text('Ajouter + QR'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '${_questions.length} question(s) enregistrée(s)',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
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
                                          label: const Text('Générer QR'),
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