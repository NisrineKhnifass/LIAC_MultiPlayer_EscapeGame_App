import 'package:flutter/material.dart';

import 'pages/qr_generator_page.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(

      title: 'QR Generator',
      debugShowCheckedModeBanner: false,
      home: const QrGeneratorPage(),

    );
  }
}
