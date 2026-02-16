import 'package:flutter/material.dart';
import '../services/pdf_qr_service.dart';
import '../services/json_service.dart';
import '../models/question.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/empty_state.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({Key? key}) : super(key: key);

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage> {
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

  Future<void> _onGeneratePressed() async {
    if (_questions.isEmpty) return;
    try {
      await exportQrPdf(_questions);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF généré avec ${_questions.length} QR codes')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Codes'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions)],
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spacingL),
                child: CustomCard(
                  padding: const EdgeInsets.all(AppConstants.spacingXL),
                  child: Column(
                    children: [
                      Icon(Icons.qr_code_2, size: 72, color: AppColors.highlight),
                      const SizedBox(height: AppConstants.spacingL),
                      Text('Génération PDF', style: AppTextStyles.h2),
                      const SizedBox(height: AppConstants.spacingS),
                      Text(
                        'PDF avec tous les QR codes',
                        style: AppTextStyles.bodySecondary,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppConstants.spacingXL),
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingL),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppConstants.radiusL),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${_questions.length}',
                              style: AppTextStyles.h1.copyWith(color: AppColors.highlight),
                            ),
                            Text('question(s)', style: AppTextStyles.bodySecondary),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingL),
                      CustomButton(
                        text: _questions.isEmpty
                            ? 'Aucune question'
                            : 'Générer PDF (${_questions.length} QR)',
                        icon: Icons.picture_as_pdf,
                        onPressed: _questions.isEmpty ? null : _onGeneratePressed,
                        fullWidth: true,
                      ),
                      if (_questions.isEmpty) ...[
                        const SizedBox(height: AppConstants.spacingM),
                        Text(
                          'Ajoutez des questions d\'abord',
                          style: AppTextStyles.small,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}