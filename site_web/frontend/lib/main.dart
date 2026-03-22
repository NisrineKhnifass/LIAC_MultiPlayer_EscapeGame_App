import 'package:flutter/material.dart';
import 'pages/auth_page.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Escape Game Admin',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const AuthPage(),
    );
  }
}