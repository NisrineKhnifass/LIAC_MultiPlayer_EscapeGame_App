import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/question.dart';
import '../services/team_service.dart';
import '../theme/app_theme.dart';
import 'lets_go_screen.dart';

enum _Mode { none, join, create }

class TeamChoiceScreen extends StatefulWidget {
  final List<Question> questions;

  const TeamChoiceScreen({super.key, this.questions = const []});

  @override
  State<TeamChoiceScreen> createState() => _TeamChoiceScreenState();
}

class _TeamChoiceScreenState extends State<TeamChoiceScreen> {
  _Mode _mode = _Mode.none;
  String? _createdPin;
  bool _isLoading = false;

  final _pinCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  static const String _baseUrl = 'http://localhost:3000';

  @override
  void dispose() {
    _pinCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  // ── Rejoindre ──────────────────────────────────────────────────────────────

  Future<void> _confirmJoin() async {
    final pin = _pinCtrl.text.trim();
    if (pin.length != 4) {
      _showSnack('Le code doit contenir 4 chiffres');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final checkResponse = await http.get(Uri.parse('$_baseUrl/teams/$pin'));
      if (checkResponse.statusCode == 404) {
        if (!mounted) return;
        _showSnack('Code invalide : équipe introuvable');
        setState(() => _isLoading = false);
        return;
      }
      final teamData = jsonDecode(checkResponse.body);
      TeamService.setCurrentTeam(Team.fromJson(teamData));
      await http.patch(Uri.parse('$_baseUrl/teams/$pin/join'));
    } catch (e) {
      debugPrint('Erreur join: $e');
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LetsGoScreen(
          teamPin: pin,
          isCreator: false,
          questions: widget.questions,
        ),
      ),
    );
  }

  // ── Créer ──────────────────────────────────────────────────────────────────

  String _generatePin() {
    return (DateTime.now().millisecondsSinceEpoch % 10000)
        .toString()
        .padLeft(4, '0');
  }

  Future<void> _confirmCreate() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showSnack("Veuillez entrer un nom d'équipe");
      return;
    }

    setState(() => _isLoading = true);

    final pin = _generatePin();
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/teams'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'teamPin': pin, 'teamName': name}),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        TeamService.setCurrentTeam(Team.fromJson(jsonDecode(response.body)));
      }
    } catch (e) {
      debugPrint('Erreur création équipe: $e');
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _createdPin = pin;
    });
  }

  void _startGame() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LetsGoScreen(
          teamPin: _createdPin!,
          isCreator: true,
          questions: widget.questions,
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return Scaffold(
      appBar: AppBar(title: const Text('VOTRE ÉQUIPE')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AVANT DE COMMENCER',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Text('Rejoignez ou créez\nvotre équipe.',
                  style: Theme.of(context).textTheme.displayMedium),

              const SizedBox(height: 40),

              // ── Rejoindre ─────────────────────────────────────────────────
              _CardTile(
                icon: Icons.login_rounded,
                title: 'REJOINDRE UNE ÉQUIPE',
                subtitle: 'Entrez le code de votre équipe',
                color: AppColors.success,
                surface: surface,
                border: border,
                selected: _mode == _Mode.join,
                onTap: _isLoading
                    ? null
                    : () => setState(() =>
                        _mode = _mode == _Mode.join ? _Mode.none : _Mode.join),
              ),

              if (_mode == _Mode.join) ...[
                const SizedBox(height: 12),
                _buildJoinForm(),
              ],

              const SizedBox(height: 16),

              // ── Créer ──────────────────────────────────────────────────────
              _CardTile(
                icon: Icons.group_add_outlined,
                title: 'CRÉER UNE ÉQUIPE',
                subtitle: 'Générez un code et invitez vos coéquipiers',
                color: AppColors.primary,
                surface: surface,
                border: border,
                selected: _mode == _Mode.create,
                onTap: _isLoading
                    ? null
                    : () => setState(() => _mode =
                        _mode == _Mode.create ? _Mode.none : _Mode.create),
              ),

              if (_mode == _Mode.create) ...[
                const SizedBox(height: 12),
                _buildCreateForm(border),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Formulaire rejoindre ───────────────────────────────────────────────────

  Widget _buildJoinForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          autofocus: true,
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 12),
          decoration:
              const InputDecoration(hintText: '0000', counterText: ''),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _isLoading ? null : _confirmJoin,
          style:
              ElevatedButton.styleFrom(backgroundColor: AppColors.success),
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('CONFIRMER'),
        ),
      ],
    );
  }

  // ── Formulaire créer ──────────────────────────────────────────────────────

  Widget _buildCreateForm(Color border) {
    if (_createdPin != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text("CODE DE L'ÉQUIPE",
              style: Theme.of(context).textTheme.labelLarge),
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
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: Center(
                  child: Text(digit,
                      style: const TextStyle(
                          fontSize: 36, fontWeight: FontWeight.w900)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.primary, size: 14),
              const SizedBox(width: 8),
              Text('Partagez ce code avec vos coéquipiers',
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _startGame,
            child: const Text('COMMENCER LE JEU'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _nameCtrl,
          maxLength: 20,
          autofocus: true,
          decoration:
              const InputDecoration(hintText: 'ex: Vikings', counterText: ''),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _isLoading ? null : _confirmCreate,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('CONFIRMER'),
        ),
      ],
    );
  }
}

// ── Widget carte ──────────────────────────────────────────────────────────────

class _CardTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color surface;
  final Color border;
  final bool selected;
  final VoidCallback? onTap;

  const _CardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.surface,
    required this.border,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.keyboard_arrow_down
                  : Icons.arrow_forward_ios_rounded,
              color: color,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
