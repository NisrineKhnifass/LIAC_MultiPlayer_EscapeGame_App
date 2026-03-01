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
      appBar: AppBar(
        title: const Text('Accueil'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.highlight],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.admin_panel_settings, color: Colors.white, size: 40),
                  const SizedBox(height: AppConstants.spacingM),
                  Text(
                    'Administration',
                    style: AppTextStyles.h2.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.home, color: AppColors.textSecondary),
              title: const Text('Accueil'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: Icon(Icons.question_answer, color: AppColors.textSecondary),
              title: const Text('Questions'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const QuestionsPage()));
              },
            ),
            ListTile(
              leading: Icon(Icons.qr_code, color: AppColors.textSecondary),
              title: const Text('QR Codes'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const QrGeneratorPage()));
              },
            ),
            const Divider(), 
            ListTile(
              leading: Icon(Icons.games, color: AppColors.highlight),
              title: const Text('Gestion du jeu'), 
              subtitle: const Text('Zones, équipes, sessions'), 
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminGamePage()));
              },
            ),
          ],
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingXL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.dashboard_outlined, size: 80, color: AppColors.highlight),
              const SizedBox(height: AppConstants.spacingL),
              Text('Bienvenue', style: AppTextStyles.h1),
              const SizedBox(height: AppConstants.spacingS),
              Text(
                'Gestion des questions et QR codes',
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}