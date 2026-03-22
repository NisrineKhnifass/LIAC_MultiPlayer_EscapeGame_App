import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';
import '../widgets/app_card.dart';
import '../widgets/app_button.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/empty_state.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class QuestionsListPage extends StatefulWidget {
  const QuestionsListPage({super.key});

  @override
  State<QuestionsListPage> createState() => _QuestionsListPageState();
}

class _QuestionsListPageState extends State<QuestionsListPage> {
  List<Question> _questions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final loaded = await JsonService.getQuestions();
      setState(() {
        _questions = loaded;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur : $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteQuestion(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirmer', style: AppTextStyles.h3),
        content: Text('Supprimer la question $id ?', style: AppTextStyles.bodySecondary),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          AppButton(
            text: 'Supprimer',
            onPressed: () => Navigator.pop(context, true),
            variant: AppButtonVariant.danger,
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await JsonService.deleteQuestion(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Question $id supprimée')),
        );
      }
      _loadQuestions();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Questions (${_questions.length})',
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions),
      ],
      body: _isLoading
          ? const LoadingIndicator()
          : _errorMessage != null
              ? EmptyState(
                  icon: Icons.error_outline,
                  title: 'Erreur',
                  subtitle: _errorMessage,
                  action: AppButton(
                    text: 'Réessayer',
                    onPressed: _loadQuestions,
                    variant: AppButtonVariant.outline,
                  ),
                )
              : _questions.isEmpty
                  ? const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Aucune question',
                      subtitle: 'Ajoutez des questions depuis la section Questions.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppConstants.spacingM),
                      itemCount: _questions.length,
                      itemBuilder: (context, index) {
                        final question = _questions[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppConstants.spacingM),
                          child: AppCard(
                            child: ExpansionTile(
                              leading: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.level1Bg,
                                  borderRadius: BorderRadius.circular(AppConstants.radiusS),
                                ),
                                child: const Icon(Icons.help_outline, color: AppColors.level1, size: 16),
                              ),
                              title: Text(question.id, style: AppTextStyles.label),
                              subtitle: Text(
                                question.statement,
                                style: AppTextStyles.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                onPressed: () => _deleteQuestion(question.id),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(AppConstants.spacingM),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Divider(),
                                      const SizedBox(height: AppConstants.spacingS),
                                      Text('Choix', style: AppTextStyles.labelSmall),
                                      const SizedBox(height: AppConstants.spacingS),
                                      ...question.choices.asMap().entries.map((e) {
                                        final isCorrect = e.key == question.correctAnswer;
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 4),
                                          child: Row(
                                            children: [
                                              Icon(
                                                isCorrect ? Icons.check_circle : Icons.circle_outlined,
                                                size: 14,
                                                color: isCorrect ? AppColors.success : AppColors.textMuted,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  e.value,
                                                  style: AppTextStyles.body.copyWith(
                                                    color: isCorrect ? AppColors.success : AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                      const SizedBox(height: AppConstants.spacingM),
                                      Container(
                                        padding: const EdgeInsets.all(AppConstants.spacingS),
                                        decoration: BoxDecoration(
                                          color: AppColors.goldLight,
                                          borderRadius: BorderRadius.circular(AppConstants.radiusS),
                                          border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.lightbulb_outline, size: 14, color: AppColors.goldDark),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(question.hint, style: AppTextStyles.caption),
                                            ),
                                          ],
                                        ),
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
    );
  }
}