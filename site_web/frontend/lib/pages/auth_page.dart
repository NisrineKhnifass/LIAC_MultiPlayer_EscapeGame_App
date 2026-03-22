import 'package:flutter/material.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'home_page.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_card.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _loginController    = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  static const _validLogin        = 'admin';
  static const _validPasswordHash =
      '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9';

  String _hashPassword(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Future<void> _authenticate() async {
    final login    = _loginController.text.trim();
    final password = _passwordController.text.trim();

    if (login.isEmpty || password.isEmpty) {
      _showError('Veuillez remplir tous les champs');
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 500));

    if (login == _validLogin && _hashPassword(password) == _validPasswordHash) {
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
    } else {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('Identifiants incorrects');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingL),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                  ),
                  child: const Icon(Icons.lock_outline, color: AppColors.navy, size: 26),
                ),
                const SizedBox(height: AppConstants.spacingM),
                Text('LIAC Admin', style: AppTextStyles.navyTitle),
                const SizedBox(height: AppConstants.spacingS),
                Text("Escape Game — Accès administrateur", style: AppTextStyles.navyBody),
                const SizedBox(height: AppConstants.spacingXL),
                AppCard(
                  padding: const EdgeInsets.all(AppConstants.spacingL),
                  child: Column(
                    children: [
                      AppTextField(
                        controller: _loginController,
                        label: 'Identifiant',
                        enabled: !_isLoading,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      const SizedBox(height: AppConstants.spacingM),
                      AppTextField(
                        controller: _passwordController,
                        label: 'Mot de passe',
                        obscureText: true,
                        enabled: !_isLoading,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      const SizedBox(height: AppConstants.spacingL),
                      AppButton(
                        text: 'Se connecter',
                        onPressed: _authenticate,
                        isLoading: _isLoading,
                        fullWidth: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}