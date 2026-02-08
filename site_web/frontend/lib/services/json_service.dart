import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const String url = 'https://liac-0.onrender.com/questions';

  // Ajouter une question
  static Future<void> saveQuestion(Question question) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(question.toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception('Impossible de sauvegarder la question');
    }
  }

  // Récupérer toutes les questions
  static Future<List<Question>> getQuestions() async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Impossible de récupérer les questions');
    }

    final List<dynamic> data = jsonDecode(response.body);
    return data.map((json) => Question.fromJson(json)).toList();
  }
}
