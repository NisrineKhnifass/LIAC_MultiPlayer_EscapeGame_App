import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';
import '../widgets/custom_card.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/empty_state.dart';
import '../widgets/custom_button.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class QuestionsListPage extends StatefulWidget {
  const QuestionsListPage({super.key});

  @override
  State<QuestionsListPage> createState() => _QuestionsListPageState();
}

class _QuestionsListPageState extends State<QuestionsListPage> {
  List<Question> questions = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final loadedQuestions = await JsonService.getQuestions();
      setState(() {
        questions = loadedQuestions;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Erreur: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _deleteQuestion(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer'),
        content: Text('Supprimer $id ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await JsonService.deleteQuestion(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$id supprimée')),
        );
      }
      _loadQuestions();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Questions (${questions.length})'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions),
        ],
      ),
      body: isLoading
          ? const LoadingIndicator()
          : errorMessage != null
              ? EmptyState(
                  icon: Icons.error_outline,
                  title: 'Erreur',
                  subtitle: errorMessage,
                  action: CustomButton(
                    text: 'Réessayer',
                    onPressed: _loadQuestions,
                  ),
                )
              : questions.isEmpty
                  ? EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Aucune question',
                      subtitle: 'Ajoutez des questions depuis "Questions"',
                    )
                  : ListView.builder(
                      itemCount: questions.length,
                      padding: const EdgeInsets.all(AppConstants.spacingM),
                      itemBuilder: (context, index) {
                        final q = questions[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppConstants.spacingM),
                          child: CustomCard(
                            child: ExpansionTile(
                              title: Text('${q.id}: ${q.enonce}', style: AppTextStyles.h3),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.expand_more),
                                  IconButton(
                                    icon: Icon(Icons.delete, color: AppColors.error),
                                    onPressed: () => _deleteQuestion(q.id),
                                  ),
                                ],
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(AppConstants.spacingM),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Choix', style: AppTextStyles.label),
                                      const SizedBox(height: AppConstants.spacingS),
                                      ...q.choix.asMap().entries.map((e) => Text(
                                            '${e.key + 1}. ${e.value}${e.key == q.bonneReponse ? " ✓" : ""}',
                                            style: AppTextStyles.body,
                                          )),
                                      const SizedBox(height: AppConstants.spacingM),
                                      Text('Indice: ${q.indice}', style: AppTextStyles.small),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}