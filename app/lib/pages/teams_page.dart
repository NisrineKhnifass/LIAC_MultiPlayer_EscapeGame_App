import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'home_screen.dart';
import '../services/team_service.dart';

// ── Palette ──────────────────────────────────────────────
const _bg = Color(0xFF0A0E1A);
const _surface = Color(0xFF111827);
const _primary = Color(0xFF1E88E5);
const _primaryDark = Color(0xFF1565C0);
const _accent = Color(0xFF90CAF9);
const _white = Colors.white;
const _grey = Color(0xFF6B7280);
const _success = Color(0xFF10B981);
const _error = Color(0xFFEF4444);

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


  // URL du backend
  static const String backendUrl = 'http://localhost:3000/teams'; //https://backend-green-grass-3790.fly.dev/teams

  void _showCreateTeamDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NOM D\'ÉQUIPE',
                style: TextStyle(
                  color: _accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choisissez votre identité',
                style: TextStyle(
                  color: _white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _teamNameController,
                autofocus: true,
                maxLength: 20,
                style: const TextStyle(color: _white, fontSize: 16),
                cursorColor: _primary,
                decoration: InputDecoration(
                  hintText: 'ex: Les Debuggers',
                  hintStyle: TextStyle(color: _grey),
                  counterText: '',
                  filled: true,
                  fillColor: _bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _primary, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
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
                      style: TextButton.styleFrom(
                        foregroundColor: _grey,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('ANNULER',
                          style: TextStyle(letterSpacing: 1.5, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _confirmCreateTeam,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: _white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: const Text('CRÉER',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              fontSize: 13)),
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

  // ── Logique backend ──────────────────────────────────────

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
    if (name.isEmpty) { _showError('Veuillez entrer un nom d\'équipe'); return; }
    if (name.length < 3) { _showError('Minimum 3 caractères'); return; }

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
        TeamService.setCurrentTeam(Team.fromJson(teamData));
        
        setState(() {
          _isCreatingTeam = false;
          _createdPin = pin;
          _teamName = name;
        });
        _teamNameController.clear();
        debugPrint('Équipe "$name" créée avec PIN: $pin');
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
      debugPrint('Erreur création équipe: $e');
    }
  }

  void _joinTeam() async {
    final pin = _pinController.text.trim();
    if (pin.length != 4) { _showError('Le code doit contenir 4 chiffres'); return; }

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

      await http.patch(Uri.parse('$backendUrl/$pin/join'));
      TeamService.setCurrentTeam(Team.fromJson(teamData));
      
      setState(() => _isJoiningTeam = false);

      debugPrint('Équipe rejointe: $teamName (PIN: $pin)');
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
      debugPrint('Erreur rejoindre équipe: $e');
    }
  }
  void _startGame() {
    debugPrint('Démarrage du jeu: $_teamName (PIN: $_createdPin)');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(color: _white)),
      backgroundColor: _error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 3),
    ));
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(color: _white)),
      backgroundColor: _success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  void dispose() {
    _pinController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  // ── Build ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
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

  // ── Vue initiale ─────────────────────────────────────────

  Widget _buildInitialView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        const Text(
          'ÉQUIPES',
          style: TextStyle(
            color: _accent,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Rejoignez\nla partie.',
          style: TextStyle(
            color: _white,
            fontSize: 36,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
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
                      color: _primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.add, color: _primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'CRÉER UNE ÉQUIPE',
                    style: TextStyle(
                      color: _white,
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
                style: TextStyle(color: _grey, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isCreatingTeam ? null : _showCreateTeamDialog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: _white,
                    disabledBackgroundColor: _primary.withOpacity(0.4),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: _isCreatingTeam
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: _white),
                        )
                      : const Text(
                          'CRÉER',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              fontSize: 14),
                        ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Séparateur
        Row(
          children: [
            Expanded(child: Divider(color: _grey.withOpacity(0.3))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('ou',
                  style: TextStyle(
                      color: _grey, fontSize: 13, letterSpacing: 1)),
            ),
            Expanded(child: Divider(color: _grey.withOpacity(0.3))),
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
                      color: _success.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child:
                        const Icon(Icons.login, color: _success, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'REJOINDRE',
                    style: TextStyle(
                      color: _white,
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
                style: TextStyle(color: _grey, fontSize: 13, height: 1.5),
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
                        color: _white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 12,
                      ),
                      cursorColor: _primary,
                      decoration: InputDecoration(
                        hintText: '0000',
                        hintStyle: TextStyle(
                            color: _grey.withOpacity(0.5),
                            letterSpacing: 12,
                            fontSize: 28),
                        counterText: '',
                        filled: true,
                        fillColor: _bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: _primary, width: 1.5),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 16),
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
                      backgroundColor: _success,
                      foregroundColor: _white,
                      disabledBackgroundColor: _success.withOpacity(0.4),
                      padding: const EdgeInsets.symmetric(
                          vertical: 18, horizontal: 20),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: _isJoiningTeam
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _white),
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

  // ── Vue équipe créée ─────────────────────────────────────

  Widget _buildTeamCreatedView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        const Text(
          'ÉQUIPE CRÉÉE',
          style: TextStyle(
            color: _success,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _teamName!,
          style: const TextStyle(
            color: _white,
            fontSize: 36,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        ),

        const SizedBox(height: 40),

        // Card PIN
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CODE ÉQUIPE',
                style: TextStyle(
                  color: _grey,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                ),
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
                      color: _bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _primary, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        digit,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: _white,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.info_outline, color: _grey, size: 14),
                  const SizedBox(width: 8),
                  Text(
                    'Partagez ce code avec vos coéquipiers',
                    style: TextStyle(color: _grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // Bouton Commencer
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _startGame,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: _white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'COMMENCER LE JEU',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 2,
                  ),
                ),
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

// ── Widget réutilisable ──────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: child,
    );
  }
}