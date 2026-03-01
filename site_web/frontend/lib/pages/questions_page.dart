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
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadNiveauDuJour),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ── SECTION NIVEAU DU JOUR ──
                  Text('Niveau du jour', style: AppTextStyles.h2),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    "Choisissez le niveau actif pour les joueurs aujourd'hui.",
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  Row(
                    children: [
                      _buildNiveauDuJourCard(1, Colors.green, Icons.looks_one),
                      const SizedBox(width: AppConstants.spacingM),
                      _buildNiveauDuJourCard(2, Colors.orange, Icons.looks_two),
                    ],
                  ),

                  const SizedBox(height: AppConstants.spacingXL),
                  const Divider(),
                  const SizedBox(height: AppConstants.spacingL),

                  // ── SECTION QUESTIONS ──
                  Text('Questions par niveau', style: AppTextStyles.h2),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    'Gérez les questions de chaque niveau.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  Row(
                    children: [
                      _buildNiveauCard(1, Colors.green, Icons.looks_one),
                      const SizedBox(width: AppConstants.spacingM),
                      _buildNiveauCard(2, Colors.orange, Icons.looks_two),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  // Card pour choisir le niveau du jour
  Widget _buildNiveauDuJourCard(int niveau, Color color, IconData icon) {
    final isActive = _niveauDuJour == niveau;
    return Expanded(
      child: GestureDetector(
        onTap: () => _setNiveauDuJour(niveau),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(AppConstants.spacingL),
          decoration: BoxDecoration(
            color: isActive ? color : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive ? color : Colors.grey.shade300,
              width: 2,
            ),
            boxShadow: isActive
                ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))]
                : [],
          ),
          child: Column(
            children: [
              Icon(isActive ? Icons.check_circle : icon,
                  color: isActive ? Colors.white : color, size: 40),
              const SizedBox(height: AppConstants.spacingS),
              Text(
                'Niveau $niveau',
                style: AppTextStyles.h3.copyWith(
                  color: isActive ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (isActive)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Actif', style: AppTextStyles.small.copyWith(color: Colors.white70)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Card pour naviguer vers les questions d'un niveau
  Widget _buildNiveauCard(int niveau, Color color, IconData icon) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => NiveauQuestionsPage(niveau: niveau, color: color)),
        ),
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spacingL),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.4), width: 1.5),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 36),
              const SizedBox(height: AppConstants.spacingS),
              Text('Niveau $niveau',
                  style: AppTextStyles.h3.copyWith(color: color, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Voir les questions',
                  style: AppTextStyles.small.copyWith(color: Colors.black54)),
              const SizedBox(height: AppConstants.spacingS),
              Icon(Icons.arrow_forward_ios, color: color, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}