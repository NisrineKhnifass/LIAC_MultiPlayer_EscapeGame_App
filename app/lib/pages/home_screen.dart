import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/JsonService.dart';
import 'qr_scan_screen.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Question> questions = [];

  @override
  void initState() {
    super.initState();
    JsonService.getQuestions().then((q) {
      setState(() => questions = q);
    }).catchError((e) {
      debugPrint("Erreur chargement questions : $e");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 5,
                color: Colors.blueGrey[50],
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    "Contexte\n\n"
                    "Hier soir, le projet a crashé et le code a été corrompu.\n"
                    "Un développeur est malheureusement décédé (paix à son code)...\n\n"
                    "Quatre membres de l'équipe étaient encore connectés après minuit.\n\n"
                    "Votre mission :\n"
                    "- Scanner les QR Codes disséminés dans le jeu.\n"
                    "- Répondre aux énigmes et questions qui apparaissent.\n"
                    "- Collecter les indices pour découvrir qui est le coupable.\n\n"
                    "Faites preuve d'observation et de logique, chaque indice compte !\n"
                    "Bonne chance, détective !",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 18,
                      color: Colors.black87,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(vertical: 20, horizontal: 50),
                  backgroundColor: Colors.grey[300],
                ),
                child: const Text(
                  "Commencer l'enquête",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QrScanScreen(questions: questions),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}