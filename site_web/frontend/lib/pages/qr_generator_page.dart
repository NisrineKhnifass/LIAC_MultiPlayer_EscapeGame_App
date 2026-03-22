import 'package:flutter/material.dart';
import '../services/pdf_qr_service.dart';
import '../services/json_service.dart';
import '../models/question.dart';
import '../widgets/app_button.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/loading_indicator.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({super.key});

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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
      }
    }
  }

  Future<void> _generatePdf() async {
    if (_questions.isEmpty) return;
    try {
      await exportQrPdf(_questions);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF généré — ${_questions.length} QR codes')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'QR Codes',
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _loadQuestions),
      ],
      body: _isLoading
          ? const LoadingIndicator()
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spacingL),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    padding: const EdgeInsets.all(AppConstants.spacingXL),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppConstants.radiusXL),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.successBg,
                            borderRadius: BorderRadius.circular(AppConstants.radiusL),
                            border: Border.all(color: AppColors.successBorder),
                          ),
                          child: const Icon(Icons.qr_code_2, size: 36, color: AppColors.success),
                        ),
                        const SizedBox(height: AppConstants.spacingL),
                        Text('Génération PDF', style: AppTextStyles.h2),
                        const SizedBox(height: AppConstants.spacingS),
                        Text(
                          'Exporte tous les QR codes dans un fichier PDF prêt à imprimer.',
                          style: AppTextStyles.bodySecondary,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppConstants.spacingXL),
                        Container(
                          padding: const EdgeInsets.all(AppConstants.spacingL),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(AppConstants.radiusL),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${_questions.length}',
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                              Text('question(s) chargée(s)', style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppConstants.spacingL),
                        AppButton(
                          text: _questions.isEmpty
                              ? 'Aucune question disponible'
                              : 'Générer PDF (${_questions.length} QR)',
                          icon: Icons.picture_as_pdf_outlined,
                          onPressed: _questions.isEmpty ? null : _generatePdf,
                          fullWidth: true,
                        ),
                        if (_questions.isEmpty) ...[
                          const SizedBox(height: AppConstants.spacingM),
                          Text(
                            "Ajoutez d'abord des questions dans la section Questions.",
                            style: AppTextStyles.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}