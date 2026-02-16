import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const String url = 'https://escape-game-liac-backend.fly.dev/questions';

  // Ajouter une question - adapté au format backend
  static Future<void> saveQuestion(Question question) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'question': question.enonce,       // enonce → question
        'choices': question.choix,         // choix → choices
        'correctIndex': question.bonneReponse,  // bonneReponse → correctIndex
        'hint': question.indice,           // indice → hint
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Impossible de sauvegarder la question');
    }
  }

  // Supprimer une question
  static Future<void> deleteQuestion(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$url/$id'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Impossible de supprimer la question');
      }
    } catch (e) {
      print('Erreur deleteQuestion: $e');
      rethrow;
    }
  }

  // Récupérer toutes les questions - mapping backend → Flutter
  static Future<List<Question>> getQuestions() async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Impossible de récupérer les questions');
      }

      final List<dynamic> data = jsonDecode(response.body);
      
      // Mapper les données du backend vers le modèle Flutter
      return data.map((json) => Question(
        id: json['id'] as String,
        enonce: json['question'] as String,  // question → enonce
        choix: List<String>.from(json['choices'] as List),  // choices → choix
        bonneReponse: json['correctIndex'] as int,  // correctIndex → bonneReponse
        indice: json['hint']?.toString() ?? '',  // hint → indice
      )).toList();
    } catch (e) {
      print('Erreur getQuestions: $e');
      rethrow;
    }
  }
}