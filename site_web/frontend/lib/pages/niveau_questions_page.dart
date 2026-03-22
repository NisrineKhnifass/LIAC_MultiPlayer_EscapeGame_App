import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/json_service.dart';
import '../services/pdf_single_qr_service.dart';
import 'add_question_page.dart';
import '../widgets/app_button.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/empty_state.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
      }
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
    return AppScaffold(
      title: 'Niveau ${widget.level}',
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.navy,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : _questions.isEmpty
              ? const EmptyState(
                  icon: Icons.help_outline,
                  title: 'Aucune question',
                  subtitle: 'Ajoutez votre première question pour ce niveau.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.spacingM,
                        AppConstants.spacingM,
                        AppConstants.spacingM,
                        0,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingM,
                          vertical: AppConstants.spacingS,
                        ),
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(AppConstants.radiusS),
                          border: Border.all(color: widget.color.withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.quiz_outlined, color: widget.color, size: 14),
                            const SizedBox(width: AppConstants.spacingS),
                            Text(
                              '${_questions.length} question(s)',
                              style: AppTextStyles.caption.copyWith(
                                color: widget.color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppConstants.spacingM),
                        itemCount: _questions.length,
                        itemBuilder: (context, index) {
                          final question = _questions[index];
                          return _QuestionCard(
                            question: question,
                            displayIndex: index + 1,
                            color: widget.color,
                            onDelete: () => _deleteQuestion(question.id),
                            onExport: () => exportSingleQrPdf(question),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final Question question;
  final int displayIndex;
  final Color color;
  final VoidCallback onDelete;
  final VoidCallback onExport;

  const _QuestionCard({
    required this.question,
    required this.displayIndex,
    required this.color,
    required this.onDelete,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.spacingM),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: ExpansionTile(
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppConstants.radiusS),
          ),
          child: Center(
            child: Text(
              'Q$displayIndex',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ),
        title: Text('Question $displayIndex', style: AppTextStyles.label),
        subtitle: Text(
          question.statement,
          style: AppTextStyles.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
                      Expanded(child: Text(question.hint, style: AppTextStyles.caption)),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingM),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      text: 'QR Code',
                      icon: Icons.qr_code,
                      onPressed: onExport,
                      variant: AppButtonVariant.outline,
                    ),
                    const SizedBox(width: AppConstants.spacingS),
                    AppButton(
                      text: 'Supprimer',
                      icon: Icons.delete_outline,
                      onPressed: onDelete,
                      variant: AppButtonVariant.danger,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}