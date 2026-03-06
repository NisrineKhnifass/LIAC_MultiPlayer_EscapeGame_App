import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';
import '../services/pdf_single_qr_service.dart';
import 'add_question_page.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../widgets/loading_indicator.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';

class LevelQuestionsPage extends StatefulWidget {
  final int level;
  final Color color;

  const LevelQuestionsPage({super.key, required this.level, required this.color});

  @override
  State<LevelQuestionsPage> createState() => _LevelQuestionsPageState();
}

class _LevelQuestionsPageState extends State<LevelQuestionsPage> {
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
      final questions = await JsonService.getQuestions(level: widget.level);
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  Future<void> _addQuestion() async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddQuestionPage(level: widget.level)),
    );
    if (success == true) _loadQuestions();
  }

  Future<void> _deleteQuestion(String id) async {
    await JsonService.deleteQuestion(id, level: widget.level);
    _loadQuestions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Questions — Niveau ${widget.level}'),
        backgroundColor: widget.color,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        backgroundColor: widget.color,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Ajouter', style: TextStyle(color: Colors.white)),
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : _questions.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.help_outline, size: 60, color: widget.color.withOpacity(0.4)),
                      const SizedBox(height: 16),
                      Text('Aucune question pour ce niveau', style: AppTextStyles.bodySecondary),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingM),
                      child: Text('${_questions.length} question(s)', style: AppTextStyles.small),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppConstants.spacingM),
                        itemCount: _questions.length,
                        itemBuilder: (context, index) {
                          final q = _questions[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppConstants.spacingM),
                            child: CustomCard(
                              child: ExpansionTile(
                                leading: Icon(Icons.help, color: widget.color),
                                title: Text('Question ${q.id}', style: AppTextStyles.h3),
                                subtitle: Text(q.statement, style: AppTextStyles.bodySecondary),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(AppConstants.spacingM),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Choix', style: AppTextStyles.label),
                                        const SizedBox(height: AppConstants.spacingS),
                                        ...q.choices.asMap().entries.map((e) => Text(
                                              '${e.key + 1}. ${e.value}${e.key == q.correctAnswer ? " ✓" : ""}',
                                              style: AppTextStyles.body,
                                            )),
                                        const SizedBox(height: AppConstants.spacingM),
                                        Text('Indice : ${q.hint}', style: AppTextStyles.small),
                                        const SizedBox(height: AppConstants.spacingM),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            CustomButton(
                                              text: 'Générer QR',
                                              icon: Icons.qr_code,
                                              onPressed: () => exportSingleQrPdf(q),
                                              variant: ButtonVariant.outline,
                                            ),
                                            const SizedBox(width: 8),
                                            CustomButton(
                                              text: 'Supprimer',
                                              icon: Icons.delete,
                                              onPressed: () => _deleteQuestion(q.id),
                                              variant: ButtonVariant.secondary,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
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
