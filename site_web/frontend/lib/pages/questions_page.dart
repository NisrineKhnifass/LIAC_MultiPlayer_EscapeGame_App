import 'package:flutter/material.dart';
import '../services/json_service.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';
import 'niveau_questions_page.dart';

class QuestionsPage extends StatefulWidget {
  const QuestionsPage({super.key});

  @override
  State<QuestionsPage> createState() => _QuestionsPageState();
}

class _QuestionsPageState extends State<QuestionsPage> {
  int _niveauDuJour = 1;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNiveauDuJour();
  }

  Future<void> _loadNiveauDuJour() async {
    final niveau = await JsonService.getNiveauDuJour();
    setState(() {
      _niveauDuJour = niveau;
      _isLoading = false;
    });
  }

  Future<void> _setNiveauDuJour(int niveau) async {
    await JsonService.setNiveauDuJour(niveau);
    setState(() => _niveauDuJour = niveau);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Niveau du jour changé : Niveau $niveau'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des questions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNiveauDuJour,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ───────── NIVEAU DU JOUR ─────────
                  Text('Niveau du jour', style: AppTextStyles.h2),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    "Choisissez le niveau actif pour les joueurs aujourd'hui.",
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppConstants.spacingM),

                  Row(
                    children: [
                      _buildNiveauDuJourCard(
                        1,
                        AppColors.niveau1,
                        AppColors.niveau1Light,
                        Icons.looks_one,
                      ),
                      const SizedBox(width: AppConstants.spacingM),
                      _buildNiveauDuJourCard(
                        2,
                        AppColors.niveau2,
                        AppColors.niveau2Light,
                        Icons.looks_two,
                      ),
                    ],
                  ),

                  const SizedBox(height: AppConstants.spacingXL),
                  const Divider(),
                  const SizedBox(height: AppConstants.spacingL),

                  // ───────── QUESTIONS PAR NIVEAU ─────────
                  Text('Questions par niveau', style: AppTextStyles.h2),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    'Gérez les questions de chaque niveau.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppConstants.spacingM),

                  Row(
                    children: [
                      _buildNiveauCard(
                        1,
                        AppColors.niveau1,
                        AppColors.niveau1Light,
                      ),
                      const SizedBox(width: AppConstants.spacingM),
                      _buildNiveauCard(
                        2,
                        AppColors.niveau2,
                        AppColors.niveau2Light,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  // ───────── CARD NIVEAU DU JOUR ─────────
  Widget _buildNiveauDuJourCard(
      int niveau, Color color, Color lightColor, IconData icon) {
    final isActive = _niveauDuJour == niveau;

    return Expanded(
      child: GestureDetector(
        onTap: () => _setNiveauDuJour(niveau),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: isActive ? color : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive ? color : AppColors.border,
              width: isActive ? 2 : 1,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    )
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ],
          ),
          child: Column(
            children: [
              Icon(
                isActive ? Icons.check_circle_rounded : icon,
                color: isActive ? Colors.white : color,
                size: 36,
              ),
              const SizedBox(height: 10),
              Text(
                'Niveau $niveau',
                style: AppTextStyles.h3.copyWith(
                  color: isActive ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.white.withOpacity(0.2)
                      : lightColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive
                      ? '✓ Actif aujourd\'hui'
                      : 'Appuyer pour activer',
                  style: AppTextStyles.small.copyWith(
                    color: isActive ? Colors.white : color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────── CARD QUESTIONS PAR NIVEAU ─────────
  Widget _buildNiveauCard(
      int niveau, Color color, Color lightColor) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                NiveauQuestionsPage(niveau: niveau, color: color),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spacingL),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.quiz_outlined,
                    color: color, size: 24),
              ),
              const SizedBox(height: AppConstants.spacingM),
              Text(
                'Niveau $niveau',
                style: AppTextStyles.h3.copyWith(color: color),
              ),
              const SizedBox(height: 4),
              Text('Voir & gérer',
                  style: AppTextStyles.small),
              const SizedBox(height: AppConstants.spacingM),
              Row(
                children: [
                  Text(
                    'Ouvrir',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: color),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_ios,
                      color: color, size: 12),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}