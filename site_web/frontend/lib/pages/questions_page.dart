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
  int _dailyLevel = 1;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDailyLevel();
  }

  Future<void> _loadDailyLevel() async {
    final level = await JsonService.getDailyLevel();
    setState(() {
      _dailyLevel = level;
      _isLoading = false;
    });
  }

  Future<void> _setDailyLevel(int level) async {
    await JsonService.setDailyLevel(level);
    setState(() => _dailyLevel = level);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Niveau du jour changé : Niveau $level'),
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
            onPressed: _loadDailyLevel,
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
                  Text('Niveau du jour', style: AppTextStyles.h2),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    "Choisissez le niveau actif pour les joueurs aujourd'hui.",
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppConstants.spacingM),

                  Row(
                    children: [
                      _buildDailyLevelCard(
                        1,
                        AppColors.niveau1,
                        AppColors.niveau1Light,
                        Icons.looks_one,
                      ),
                      const SizedBox(width: AppConstants.spacingM),
                      _buildDailyLevelCard(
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

                  Text('Questions par niveau', style: AppTextStyles.h2),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    'Gérez les questions de chaque niveau.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppConstants.spacingM),

                  Row(
                    children: [
                      _buildLevelCard(
                        1,
                        AppColors.niveau1,
                        AppColors.niveau1Light,
                      ),
                      const SizedBox(width: AppConstants.spacingM),
                      _buildLevelCard(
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

  Widget _buildDailyLevelCard(
      int level, Color color, Color lightColor, IconData icon) {
    final isActive = _dailyLevel == level;

    return Expanded(
      child: GestureDetector(
        onTap: () => _setDailyLevel(level),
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
                'Niveau $level',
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
                      ? "✓ Actif aujourd'hui"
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

  Widget _buildLevelCard(int level, Color color, Color lightColor) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                LevelQuestionsPage(level: level, color: color),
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
                'Niveau $level',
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
