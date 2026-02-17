import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'pages/auth_page.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme : AppTheme.minimal,
      title: 'Escape Game Admin',
      debugShowCheckedModeBanner: false,
      home: const AuthPage(),

    );
  }
}
