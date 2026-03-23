import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'teams_page.dart';

enum _AuthMode { login, register, guest }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthMode _mode = _AuthMode.login;
  bool _isLoading = false;

  final _loginUsernameCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();

  final _regNomCtrl = TextEditingController();
  final _regPrenomCtrl = TextEditingController();
  final _regUsernameCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();

  @override
  void dispose() {
    _loginUsernameCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _regNomCtrl.dispose();
    _regPrenomCtrl.dispose();
    _regUsernameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_loginUsernameCtrl.text.trim().isEmpty ||
        _loginPasswordCtrl.text.trim().isEmpty) {
      _showSnack('Veuillez remplir tous les champs');
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const TeamsPage()),
    );
  }

  Future<void> _handleRegister() async {
    final fields = [
      _regNomCtrl,
      _regPrenomCtrl,
      _regUsernameCtrl,
      _regEmailCtrl,
      _regPasswordCtrl,
    ];
    if (fields.any((c) => c.text.trim().isEmpty)) {
      _showSnack('Veuillez remplir tous les champs');
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const TeamsPage()),
    );
  }

  Future<void> _handleGuest() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen(isGuest: true)),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface2 : AppColors.lightSurface2;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final text = isDark ? AppColors.darkText : AppColors.lightText;
    final textSub = isDark ? AppColors.darkTextSub : AppColors.lightTextSub;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(text, textSub),
                  const SizedBox(height: 40),
                  _buildModeSelector(surface, border, textSub),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: switch (_mode) {
                      _AuthMode.login => _buildLoginForm(
                          key: const ValueKey('login'),
                        ),
                      _AuthMode.register => _buildRegisterForm(
                          key: const ValueKey('register'),
                        ),
                      _AuthMode.guest => _buildGuestForm(
                          surface,
                          border,
                          textSub,
                          key: const ValueKey('guest'),
                        ),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Hero ────────────────────────────────────────────────────────────────

  Widget _buildHero(Color text, Color textSub) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.35),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.lock_outline, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 20),
        Text(
          'ESCAPE GAME',
          style: TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 52,
            letterSpacing: 6,
            color: text,
            height: 1,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'LIAC — Bienvenue',
          style: TextStyle(fontSize: 13, color: textSub, letterSpacing: 1),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ─── Mode selector ───────────────────────────────────────────────────────

  Widget _buildModeSelector(Color surface, Color border, Color textSub) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _buildModeTab('CONNEXION', _AuthMode.login, textSub),
          _buildModeTab('INSCRIPTION', _AuthMode.register, textSub),
          _buildModeTab('INVITÉ', _AuthMode.guest, textSub),
        ],
      ),
    );
  }

  Widget _buildModeTab(String label, _AuthMode mode, Color textSub) {
    final selected = _mode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: _isLoading ? null : () => setState(() => _mode = mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 12,
              letterSpacing: 1.5,
              color: selected ? Colors.white : textSub,
            ),
          ),
        ),
      ),
    );
  }

  // ─── Login form ──────────────────────────────────────────────────────────

  Widget _buildLoginForm({Key? key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          controller: _loginUsernameCtrl,
          hint: "Nom d'utilisateur",
          icon: Icons.person_outline,
        ),
        const SizedBox(height: 12),
        _field(
          controller: _loginPasswordCtrl,
          hint: 'Mot de passe',
          icon: Icons.lock_outline,
          obscure: true,
        ),
        const SizedBox(height: 24),
        _primaryButton('SE CONNECTER', _handleLogin),
      ],
    );
  }

  // ─── Register form ───────────────────────────────────────────────────────

  Widget _buildRegisterForm({Key? key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _field(
                controller: _regNomCtrl,
                hint: 'Nom',
                icon: Icons.person_outline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _field(
                controller: _regPrenomCtrl,
                hint: 'Prénom',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _field(
          controller: _regUsernameCtrl,
          hint: "Nom d'utilisateur",
          icon: Icons.alternate_email,
        ),
        const SizedBox(height: 12),
        _field(
          controller: _regEmailCtrl,
          hint: 'Email',
          icon: Icons.email_outlined,
          keyboard: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),
        _field(
          controller: _regPasswordCtrl,
          hint: 'Mot de passe',
          icon: Icons.lock_outline,
          obscure: true,
        ),
        const SizedBox(height: 24),
        _primaryButton("S'INSCRIRE", _handleRegister),
      ],
    );
  }

  // ─── Guest form ──────────────────────────────────────────────────────────

  Widget _buildGuestForm(Color surface, Color border, Color textSub,
      {Key? key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline,
                  size: 40,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Mode invité',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Jouez sans compte. Vos progrès ne seront pas sauvegardés.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: textSub),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _primaryButton("JOUER EN TANT QU'INVITÉ", _handleGuest),
      ],
    );
  }

  // ─── Shared helpers ──────────────────────────────────────────────────────

  Widget _field({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    bool obscure = false,
    TextInputType? keyboard,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      enabled: !_isLoading,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: icon != null ? Icon(icon, size: 20) : null,
      ),
    );
  }

  Widget _primaryButton(String label, Future<void> Function() onTap) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onTap,
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}
