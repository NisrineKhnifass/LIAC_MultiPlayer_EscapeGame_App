import 'package:flutter/material.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'home_page.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_card.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final TextEditingController _loginController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  static const String _validLogin = "admin";
  static const String _validPasswordHash =
      "240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9";

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  void _authenticate() async {
    final login = _loginController.text.trim();
    final password = _passwordController.text.trim();

    if (login.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs')),
      );
      return;
    }

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 500));

    if (login == _validLogin && _hashPassword(password) == _validPasswordHash) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } else {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Identifiants incorrects')),
      );
    }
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
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingL),
          child: CustomCard(
            padding: const EdgeInsets.all(AppConstants.spacingXL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 64, color: AppColors.highlight),
                const SizedBox(height: AppConstants.spacingL),
                Text('Accès administrateur', style: AppTextStyles.h2),
                const SizedBox(height: AppConstants.spacingS),
                Text(
                  'Authentifiez-vous pour accéder',
                  style: AppTextStyles.bodySecondary,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppConstants.spacingXL),
                CustomTextField(
                  controller: _loginController,
                  label: 'Identifiant',
                  enabled: !_isLoading,
                  prefixIcon: const Icon(Icons.person),
                ),
                const SizedBox(height: AppConstants.spacingM),
                CustomTextField(
                  controller: _passwordController,
                  label: 'Mot de passe',
                  obscureText: true,
                  enabled: !_isLoading,
                  prefixIcon: const Icon(Icons.lock),
                ),
                const SizedBox(height: AppConstants.spacingL),
                CustomButton(
                  text: 'Se connecter',
                  onPressed: _authenticate,
                  isLoading: _isLoading,
                  fullWidth: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
