import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme/app_theme.dart';
import '../services/team_service.dart';  // ⬅️ Ajouté depuis merging_final
import 'home_screen.dart';
import '../services/game_timer_service.dart';

class TeamsPage extends StatefulWidget {
  const TeamsPage({super.key});

  @override
  State<TeamsPage> createState() => _TeamsPageState();
}

class _TeamsPageState extends State<TeamsPage> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _teamNameController = TextEditingController();
  bool _isCreatingTeam = false;
  bool _isJoiningTeam = false;
  String? _createdPin;
  String? _teamName;

  // ⬇️ URL du backend - change selon environnement
  static const String backendUrl = 'http://localhost:3000/teams';
  // Pour production : 'https://backend-green-grass-3790.fly.dev/teams'

  void _showCreateTeamDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NOM D\'ÉQUIPE',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choisissez votre identité',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _teamNameController,
                autofocus: true,
                maxLength: 20,
                decoration: const InputDecoration(
                  hintText: 'ex: Les Debuggers',
                  counterText: '',
                ),
                onSubmitted: (_) => _confirmCreateTeam(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        _teamNameController.clear();
                        Navigator.pop(context);
                      },
                      child: const Text('ANNULER',
                          style: TextStyle(letterSpacing: 1.5, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _confirmCreateTeam,
                      child: const Text('CRÉER'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String> _generateUniquePIN() async {
    for (int i = 0; i < 10; i++) {
      final pin = (DateTime.now().millisecondsSinceEpoch % 10000)
          .toString()
          .padLeft(4, '0');
      try {
        final response = await http.get(Uri.parse('$backendUrl/$pin'));
        if (response.statusCode == 404) return pin;
        await Future.delayed(const Duration(milliseconds: 10));
      } catch (e) {
        debugPrint('Erreur vérification PIN: $e');
        return pin;
      }
    }
    return (DateTime.now().millisecondsSinceEpoch % 10000)
        .toString()
        .padLeft(4, '0');
  }

  void _confirmCreateTeam() async {
    final name = _teamNameController.text.trim();
    if (name.isEmpty) {
      _showError('Veuillez entrer un nom d\'équipe');
      return;
    }
    if (name.length < 3) {
      _showError('Minimum 3 caractères');
      return;
    }

    Navigator.pop(context);
    setState(() => _isCreatingTeam = true);

    try {
      final pin = await _generateUniquePIN();
      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'teamPin': pin, 'teamName': name}),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final teamData = jsonDecode(response.body);
        
        // ⬇️ AJOUTÉ : Sauvegarde l'équipe dans TeamService
        TeamService.setCurrentTeam(Team.fromJson(teamData));
        
        setState(() {
          _isCreatingTeam = false;
          _createdPin = pin;
          _teamName = name;
        });
        _teamNameController.clear();
        debugPrint('✅ Équipe "$name" créée avec PIN: $pin');
      } else if (response.statusCode == 409) {
        setState(() => _isCreatingTeam = false);
        _showError('PIN déjà utilisé. Réessayez.');
      } else {
        setState(() => _isCreatingTeam = false);
        _showError('Erreur de création: ${response.body}');
      }
    } catch (e) {
      setState(() => _isCreatingTeam = false);
      _showError('Erreur réseau: impossible de contacter le serveur');
      debugPrint('❌ Erreur création équipe: $e');
    }
  }

  void _joinTeam() async {
    final pin = _pinController.text.trim();
    if (pin.length != 4) {
      _showError('Le code doit contenir 4 chiffres');
      return;
    }

    setState(() => _isJoiningTeam = true);

    try {
      final checkResponse = await http.get(Uri.parse('$backendUrl/$pin'));

      if (checkResponse.statusCode == 404) {
        setState(() => _isJoiningTeam = false);
        _showError('Code invalide : équipe introuvable');
        return;
      }
      if (checkResponse.statusCode != 200) {
        setState(() => _isJoiningTeam = false);
        _showError('Erreur serveur');
        return;
      }

      final teamData = jsonDecode(checkResponse.body);
      final teamName = teamData['teamName'] ?? 'Équipe $pin';

      // ⬇️ FIX : Sauvegarder l'équipe AVANT de patcher
      TeamService.setCurrentTeam(Team.fromJson(teamData));
      
      await http.patch(Uri.parse('$backendUrl/$pin/join'));

      setState(() => _isJoiningTeam = false);

      debugPrint('✅ Équipe rejointe: $teamName (PIN: $pin)');
      _showSuccess('Équipe "$teamName" rejointe !');

      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } catch (e) {
      setState(() => _isJoiningTeam = false);
      _showError('Erreur réseau: impossible de contacter le serveur');
      debugPrint('❌ Erreur rejoindre équipe: $e');
    }
  }

  void _startGame() {
    GameTimerService().reset();
    GameTimerService().start();
    debugPrint('Démarrage: $_teamName (PIN: $_createdPin)');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppColors.error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  void dispose() {
    _pinController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: _createdPin == null
              ? _buildInitialView()
              : _buildTeamCreatedView(),
        ),
      ),
    );
  }

  Widget _buildInitialView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Text(
          'ÉQUIPES',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Rejoignez\nla partie.',
          style: Theme.of(context).textTheme.displayLarge,
        ),

        const SizedBox(height: 48),

        // Card Créer
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.add, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'CRÉER UNE ÉQUIPE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Générez un code et invitez vos coéquipiers',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isCreatingTeam ? null : _showCreateTeamDialog,
                  child: _isCreatingTeam
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('CRÉER'),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Séparateur
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('ou', style: Theme.of(context).textTheme.bodyMedium),
            ),
            const Expanded(child: Divider()),
          ],
        ),

        const SizedBox(height: 16),

        // Card Rejoindre
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child:
                        Icon(Icons.login, color: AppColors.success, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'REJOINDRE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Entrez le code à 4 chiffres de votre équipe',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pinController,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 12,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0000',
                        counterText: '',
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isJoiningTeam ? null : _joinTeam,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      padding: const EdgeInsets.symmetric(
                          vertical: 18, horizontal: 20),
                    ),
                    child: _isJoiningTeam
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.arrow_forward, size: 22),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTeamCreatedView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ÉQUIPE CRÉÉE',
          style: TextStyle(
            color: AppColors.success,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _teamName!,
          style: Theme.of(context).textTheme.displayLarge,
        ),

        const SizedBox(height: 40),

        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CODE ÉQUIPE',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _createdPin!.split('').map((digit) {
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 60,
                    height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        digit,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.primary, size: 14),
                  const SizedBox(width: 8),
                  Text(
                    'Partagez ce code avec vos coéquipiers',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _startGame,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('COMMENCER LE JEU'),
                SizedBox(width: 10),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkBorder
              : AppColors.lightBorder,
        ),
      ),
      child: child,
    );
  }
}