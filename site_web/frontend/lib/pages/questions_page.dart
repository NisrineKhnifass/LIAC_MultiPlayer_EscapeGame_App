import 'package:flutter/material.dart';
import '../models/question.dart';
import 'add_question_page.dart';
import '../services/pdf_single_qr_service.dart';
import 'questions_list_page.dart';
import '../services/json_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/empty_state.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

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
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    }
  }

  Future<void> _ajouterQuestion() async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const AddQuestionPage()),
    );
    if (success == true) _loadQuestions();
  }

  Future<void> _ajouterQuestionEtQr() async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const AddQuestionPage()),
    );
    if (success == true) {
      await _loadQuestions();
      if (_questions.isNotEmpty) {
        await exportSingleQrPdf(_questions.last);
      }
    }
  }

  Future<void> _voirToutesLesQuestions() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const QuestionsListPage()),
    );
    _loadQuestions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des questions'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions),
          IconButton(icon: const Icon(Icons.list), onPressed: _voirToutesLesQuestions),
        ],
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : _questions.isEmpty
              ? EmptyState(
                  icon: Icons.help_outline,
                  title: 'Aucune question',
                  subtitle: 'Ajoutez votre première question',
                  action: CustomButton(
                    text: 'Ajouter une question',
                    icon: Icons.add,
                    onPressed: _ajouterQuestion,
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingM),
                      child: Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              text: 'Ajouter',
                              icon: Icons.add,
                              onPressed: _ajouterQuestion,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingM),
                          Expanded(
                            child: CustomButton(
                              text: 'Ajouter + QR',
                              icon: Icons.qr_code,
                              onPressed: _ajouterQuestionEtQr,
                              variant: ButtonVariant.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingM),
                      child: Text('${_questions.length} question(s)', style: AppTextStyles.small),
                    ),
                    const SizedBox(height: AppConstants.spacingS),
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
                                leading: Icon(Icons.help, color: AppColors.highlight),
                                title: Text('Question ${q.id}', style: AppTextStyles.h3),
                                subtitle: Text(q.enonce, style: AppTextStyles.bodySecondary),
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
                                        Text('Indice : ${q.indice}', style: AppTextStyles.small),
                                        const SizedBox(height: AppConstants.spacingM),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: CustomButton(
                                            text: 'Générer QR',
                                            icon: Icons.qr_code,
                                            onPressed: () => exportSingleQrPdf(q),
                                            variant: ButtonVariant.outline,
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
                    ),
                  ],
                ),
    );
  }
}