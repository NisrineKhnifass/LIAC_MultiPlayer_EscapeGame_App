import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Site Web Escape Game',
      home: Scaffold(
        appBar: AppBar(title: const Text('Site Web Escape Game')),
        body: const Center(child: Text('Hello, Web!')),
      ),
    );
  }
}
