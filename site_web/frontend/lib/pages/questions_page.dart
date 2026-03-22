import 'package:flutter/material.dart';
import '../services/json_service.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/loading_indicator.dart';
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
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Niveau du jour : Niveau $level')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Questions',
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _loadDailyLevel),
      ],
      body: _isLoading
          ? const LoadingIndicator()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSection(
                    icon: Icons.today_outlined,
                    iconColor: AppColors.level1,
                    iconBg: AppColors.level1Bg,
                    title: 'Niveau du jour',
                    subtitle: "Niveau actif pour les joueurs aujourd'hui.",
                    child: Row(
                      children: [
                        Expanded(child: _LevelToggle(
                          level: 1,
                          color: AppColors.level1,
                          bg: AppColors.level1Bg,
                          isActive: _dailyLevel == 1,
                          onTap: () => _setDailyLevel(1),
                        )),
                        const SizedBox(width: AppConstants.spacingM),
                        Expanded(child: _LevelToggle(
                          level: 2,
                          color: AppColors.level2,
                          bg: AppColors.level2Bg,
                          isActive: _dailyLevel == 2,
                          onTap: () => _setDailyLevel(2),
                        )),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingL),
                  _buildSection(
                    icon: Icons.quiz_outlined,
                    iconColor: AppColors.success,
                    iconBg: AppColors.successBg,
                    title: 'Gérer les questions',
                    subtitle: 'Consultez et modifiez les questions de chaque niveau.',
                    child: Row(
                      children: [
                        Expanded(child: _LevelCard(
                          level: 1, color: AppColors.level1, bg: AppColors.level1Bg,
                        )),
                        const SizedBox(width: AppConstants.spacingM),
                        Expanded(child: _LevelCard(
                          level: 2, color: AppColors.level2, bg: AppColors.level2Bg,
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingL),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AppConstants.radiusS)),
                child: Icon(icon, color: iconColor, size: 16),
              ),
              const SizedBox(width: AppConstants.spacingS),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.h3),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingM),
          const Divider(),
          const SizedBox(height: AppConstants.spacingM),
          child,
        ],
      ),
    );
  }
}

class _LevelToggle extends StatelessWidget {
  final int level;
  final Color color;
  final Color bg;
  final bool isActive;
  final VoidCallback onTap;

  const _LevelToggle({
    required this.level,
    required this.color,
    required this.bg,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppConstants.spacingM),
        decoration: BoxDecoration(
          color: isActive ? AppColors.goldLight : AppColors.background,
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          border: Border.all(
            color: isActive ? AppColors.gold.withOpacity(0.5) : AppColors.border,
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              isActive ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: isActive ? AppColors.goldDark : AppColors.textMuted,
              size: 28,
            ),
            const SizedBox(height: AppConstants.spacingS),
            Text('Niveau $level', style: AppTextStyles.h3.copyWith(
              color: isActive ? AppColors.navy : AppColors.textPrimary,
            )),
            const SizedBox(height: 4),
            Text(
              isActive ? "✓ Actif aujourd'hui" : 'Appuyer pour activer',
              style: AppTextStyles.caption.copyWith(
                color: isActive ? AppColors.goldDark : AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final int level;
  final Color color;
  final Color bg;

  const _LevelCard({required this.level, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LevelQuestionsPage(level: level, color: color)),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacingM),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppConstants.radiusS)),
              child: Icon(Icons.quiz_outlined, color: color, size: 18),
            ),
            const SizedBox(width: AppConstants.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Niveau $level', style: AppTextStyles.label.copyWith(color: color)),
                  Text('Voir & gérer', style: AppTextStyles.caption),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 12),
          ],
        ),
      ),
    );
  }
}