import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'qr_generator_page.dart';
import 'questions_page.dart';
import 'admin_game_page.dart';
import '../services/json_service.dart';
import '../theme/colors.dart';
import '../theme/text_styles.dart';
import '../theme/constants.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _dailyLevel     = 1;
  int _totalQuestions = 0;
  int _activeTeams    = 0;
  int _freeZones      = 0;
  int _totalZones     = 0;
  List<dynamic> _zones = [];
  Timer? _refreshTimer;

  static const _baseUrl = 'https://backend-green-grass-3790.fly.dev';

  @override
  void initState() {
    super.initState();
    _loadAll();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _loadGameStatus();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadQuestionCount(), _loadGameStatus(), _loadDailyLevel()]);
  }

  Future<void> _loadDailyLevel() async {
    final level = await JsonService.getDailyLevel();
    if (mounted) setState(() => _dailyLevel = level);
  }

  Future<void> _loadQuestionCount() async {
    try {
      final q1 = await JsonService.getQuestions(level: 1);
      final q2 = await JsonService.getQuestions(level: 2);
      if (mounted) setState(() => _totalQuestions = q1.length + q2.length);
    } catch (_) {}
  }

  Future<void> _loadGameStatus() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/game/status'));
      if (response.statusCode == 200 && mounted) {
        final data   = jsonDecode(response.body);
        final stats  = data['stats']  as Map<String, dynamic>;
        final config = data['config'] as Map<String, dynamic>;
        setState(() {
          _activeTeams = stats['activeTeams'] as int;
          _freeZones   = stats['freeZones']   as int;
          _totalZones  = config['totalZones'] as int;
          _zones       = config['zones']      as List;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: const Text('LIAC Admin'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: AppConstants.spacingM),
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingM,
              vertical: AppConstants.spacingS,
            ),
            decoration: BoxDecoration(
              color: AppColors.goldLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 6, height: 6,
                  decoration: const BoxDecoration(color: Color(0xFF2ECC71), shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                const Text('Session active',
                    style: TextStyle(fontSize: 11, color: AppColors.onNavy, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHero(),
            const SizedBox(height: AppConstants.spacingL),
            _sectionLabel('Actions rapides'),
            const SizedBox(height: AppConstants.spacingM),
            Row(
              children: [
                Expanded(child: _ActionCard(
                  icon: Icons.quiz_outlined,
                  iconColor: AppColors.level1,
                  iconBg: AppColors.level1Bg,
                  title: 'Questions',
                  subtitle: 'Gérer les niveaux 1 et 2',
                  badge: 'Niv. $_dailyLevel actif',
                  badgeColor: AppColors.goldDark,
                  badgeBg: AppColors.goldLight,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const QuestionsPage())),
                )),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(child: _ActionCard(
                  icon: Icons.qr_code_2_outlined,
                  iconColor: AppColors.success,
                  iconBg: AppColors.successBg,
                  title: 'QR Codes',
                  subtitle: 'Générer et exporter le PDF',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const QrGeneratorPage())),
                )),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(child: _ActionCard(
                  icon: Icons.games_outlined,
                  iconColor: AppColors.warning,
                  iconBg: AppColors.warningBg,
                  title: 'Gestion du jeu',
                  subtitle: 'Sessions, zones et équipes',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AdminGamePage())),
                )),
              ],
            ),
            const SizedBox(height: AppConstants.spacingL),
            _sectionLabel('État en direct'),
            const SizedBox(height: AppConstants.spacingM),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _NiveauPanel(
                  dailyLevel: _dailyLevel,
                  onGoToQuestions: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const QuestionsPage())),
                )),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(child: _ZonesPanel(
                  zones: _zones,
                  totalZones: _totalZones,
                  onGoToGame: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AdminGamePage())),
                )),
              ],
            ),
            const SizedBox(height: AppConstants.spacingL),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spacingL),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(AppConstants.radiusXL),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.goldLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                  ),
                  child: Text('🎮  Escape Game LIAC',
                      style: AppTextStyles.caption.copyWith(
                          color: AppColors.gold, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: AppConstants.spacingM),
                Text('Tableau de bord', style: AppTextStyles.navyTitle),
                const SizedBox(height: AppConstants.spacingS),
                Text("Gérez les questions, QR codes et les sessions de jeu.",
                    style: AppTextStyles.navyBody),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.spacingL),
          Row(
            children: [
              _HeroStat(value: '$_totalQuestions', label: 'Questions'),
              _heroDivider(),
              _HeroStat(value: '$_activeTeams', label: 'Équipes'),
              _heroDivider(),
              _HeroStat(value: '$_freeZones/$_totalZones', label: 'Zones libres'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroDivider() => Container(
        width: 1, height: 40,
        margin: const EdgeInsets.symmetric(horizontal: AppConstants.spacingL),
        color: AppColors.onNavyDim,
      );

  Widget _sectionLabel(String text) => Text(
        text.toUpperCase(),
        style: AppTextStyles.labelSmall,
      );

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.surface,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingL, AppConstants.spacingXL,
              AppConstants.spacingL, AppConstants.spacingL,
            ),
            color: AppColors.navy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                  child: const Icon(Icons.admin_panel_settings, color: AppColors.navy, size: 22),
                ),
                const SizedBox(height: AppConstants.spacingM),
                Text('Administration',
                    style: AppTextStyles.h3.copyWith(color: AppColors.onNavy)),
                Text('Escape Game LIAC',
                    style: AppTextStyles.caption.copyWith(color: AppColors.onNavyMuted)),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingS),
          _drawerItem(context, Icons.home_outlined, 'Accueil',
              () => Navigator.pop(context)),
          _drawerItem(context, Icons.quiz_outlined, 'Questions', () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const QuestionsPage()));
          }),
          _drawerItem(context, Icons.qr_code_2_outlined, 'QR Codes', () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const QrGeneratorPage()));
          }),
          const Divider(indent: AppConstants.spacingM, endIndent: AppConstants.spacingM),
          _drawerItem(context, Icons.games_outlined, 'Gestion du jeu', () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminGamePage()));
          }),
        ],
      ),
    );
  }

  Widget _drawerItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, size: AppConstants.iconM, color: AppColors.textSecondary),
      title: Text(label, style: AppTextStyles.body),
      onTap: onTap,
      horizontalTitleGap: AppConstants.spacingS,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusM)),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingM, vertical: 2),
    );
  }
}

// ── Widgets stateless ────────────────────────────────────────────────────────

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeroStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(
          fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.gold)),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption.copyWith(color: AppColors.onNavyMuted)),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor, iconBg;
  final String title, subtitle;
  final String? badge;
  final Color? badgeColor, badgeBg;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon, required this.iconColor, required this.iconBg,
    required this.title, required this.subtitle, required this.onTap,
    this.badge, this.badgeColor, this.badgeBg,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacingM),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: iconBg,
                      borderRadius: BorderRadius.circular(AppConstants.radiusM)),
                  child: Icon(icon, color: iconColor, size: AppConstants.iconM),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: badgeBg,
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(badge!,
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: badgeColor)),
                  ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingM),
            Text(title, style: AppTextStyles.h3),
            const SizedBox(height: 2),
            Text(subtitle, style: AppTextStyles.caption),
            const SizedBox(height: AppConstants.spacingM),
            Row(
              children: [
                Text('Accéder',
                    style: AppTextStyles.labelSmall.copyWith(color: iconColor)),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward, color: iconColor, size: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NiveauPanel extends StatelessWidget {
  final int dailyLevel;
  final VoidCallback onGoToQuestions;
  const _NiveauPanel({required this.dailyLevel, required this.onGoToQuestions});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingM),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(color: AppColors.level1Bg,
                  borderRadius: BorderRadius.circular(AppConstants.radiusS)),
              child: const Icon(Icons.quiz_outlined, color: AppColors.level1, size: 14),
            ),
            const SizedBox(width: AppConstants.spacingS),
            Text('Niveau du jour', style: AppTextStyles.h3),
          ]),
          const SizedBox(height: AppConstants.spacingM),
          _LevelRow(level: 1, count: null, isActive: dailyLevel == 1),
          const SizedBox(height: AppConstants.spacingS),
          _LevelRow(level: 2, count: null, isActive: dailyLevel == 2),
          const SizedBox(height: AppConstants.spacingM),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onGoToQuestions,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
              child: const Text('Gérer'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  final int level;
  final int? count;
  final bool isActive;
  const _LevelRow({required this.level, required this.count, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isActive ? AppColors.goldLight : AppColors.background,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: isActive ? AppColors.gold.withOpacity(0.4) : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Niveau $level', style: AppTextStyles.label),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isActive ? AppColors.gold.withOpacity(0.2) : AppColors.border,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isActive ? 'Actif' : 'Inactif',
              style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.w600,
                color: isActive ? AppColors.goldDark : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZonesPanel extends StatelessWidget {
  final List<dynamic> zones;
  final int totalZones;
  final VoidCallback onGoToGame;

  const _ZonesPanel({
    required this.zones,
    required this.totalZones,
    required this.onGoToGame,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingM),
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
                width: 28, height: 28,
                decoration: BoxDecoration(color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(AppConstants.radiusS)),
                child: const Icon(Icons.map_outlined, color: AppColors.success, size: 14),
              ),
              const SizedBox(width: AppConstants.spacingS),
              Text('Zones de jeu', style: AppTextStyles.h3),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.successBorder),
                ),
                child: Row(children: [
                  Container(width: 5, height: 5,
                      decoration: const BoxDecoration(color: Color(0xFF2ECC71), shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  Text('Live', style: AppTextStyles.caption.copyWith(color: AppColors.success)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingM),
          zones.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppConstants.spacingL),
                    child: Text('Aucune session active',
                        style: AppTextStyles.caption.copyWith(color: AppColors.textMuted)),
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                    childAspectRatio: 1,
                  ),
                  itemCount: zones.length,
                  itemBuilder: (context, i) {
                    final isBusy = zones[i] != 0;
                    return Container(
                      decoration: BoxDecoration(
                        color: isBusy ? AppColors.warningBg : AppColors.successBg,
                        borderRadius: BorderRadius.circular(AppConstants.radiusS),
                        border: Border.all(
                          color: isBusy ? AppColors.warningBorder : AppColors.successBorder,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Z${i + 1}', style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w600,
                            color: isBusy ? AppColors.warning : AppColors.success,
                          )),
                          Text(isBusy ? 'Occ.' : 'Lib.', style: TextStyle(
                            fontSize: 9,
                            color: isBusy ? AppColors.warning : AppColors.success,
                          )),
                        ],
                      ),
                    );
                  },
                ),
          const SizedBox(height: AppConstants.spacingM),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onGoToGame,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
              child: const Text('Gérer'),
            ),
          ),
        ],
      ),
    );
  }
}