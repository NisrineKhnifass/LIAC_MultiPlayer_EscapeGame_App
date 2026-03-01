import 'package:flutter/material.dart';
import 'qr_generator_page.dart';
import 'questions_page.dart';
import '../theme/colors.dart';
import '../theme/text_styles.dart';
import '../theme/constants.dart';
import 'config_page.dart';  

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.highlight, AppColors.highlightDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.lock_outline, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text('LIAC Admin', style: AppTextStyles.h3),
          ],
        ),
      ),
      drawer: _buildDrawer(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF2D3A5E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '🎮 Escape Game',
                      style: AppTextStyles.small.copyWith(color: Colors.white70),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  Text(
                    'Tableau de bord',
                    style: AppTextStyles.h1.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    'Gérez les questions et QR codes de votre escape game.',
                    style: AppTextStyles.body.copyWith(color: Colors.white60),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppConstants.spacingXL),
            Text('Actions rapides', style: AppTextStyles.h3),
            const SizedBox(height: AppConstants.spacingM),

            // Cards actions
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    icon: Icons.quiz_outlined,
                    title: 'Questions',
                    subtitle: 'Gérer les niveaux',
                    color: AppColors.highlight,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const QuestionsPage())),
                  ),
                ),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(
                  child: _buildActionCard(
                    context,
                    icon: Icons.qr_code_2_outlined,
                    title: 'QR Codes',
                    subtitle: 'Générer et exporter',
                    color: AppColors.niveau2,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const QrGeneratorPage())),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppConstants.spacingL),

            // Info cards
            _buildInfoCard(
              icon: Icons.info_outline,
              title: 'Comment ça marche ?',
              content: 'Choisissez le niveau du jour dans la section Questions. '
                  "L'application mobile récupérera automatiquement les bonnes questions.",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacingL),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: AppConstants.spacingM),
            Text(title, style: AppTextStyles.h3),
            const SizedBox(height: 4),
            Text(subtitle, style: AppTextStyles.small),
            const SizedBox(height: AppConstants.spacingM),
            Row(
              children: [
                Text('Accéder', style: AppTextStyles.label.copyWith(color: color)),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward, color: color, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingL),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.highlight.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.highlight, size: 22),
          const SizedBox(width: AppConstants.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.label),
                const SizedBox(height: 4),
                Text(content, style: AppTextStyles.small),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: Container(
        color: AppColors.primary,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, Color(0xFF2D3A5E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.highlight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 26),
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  Text('Administration',
                      style: AppTextStyles.h2.copyWith(color: Colors.white)),
                  Text('Escape Game LIAC',
                      style: AppTextStyles.small.copyWith(color: Colors.white54)),
                ],
              ),
            ),
            _buildDrawerItem(context, Icons.home_outlined, 'Accueil',
                () => Navigator.pop(context)),
            _buildDrawerItem(context, Icons.quiz_outlined, 'Questions', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const QuestionsPage()));
            }),
            _buildDrawerItem(context, Icons.qr_code_2_outlined, 'QR Codes', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const QrGeneratorPage()));
            }),
            const Divider(color: Colors.white24, thickness: 1, height: 20),
            
            _buildDrawerItem(context, Icons.games, 'Gestion du jeu', () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminGamePage()));
                  }),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white60, size: 22),
      title: Text(label,
          style: AppTextStyles.body.copyWith(color: Colors.white70)),
      onTap: onTap,
      horizontalTitleGap: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      hoverColor: Colors.white10,
    );
  }
}