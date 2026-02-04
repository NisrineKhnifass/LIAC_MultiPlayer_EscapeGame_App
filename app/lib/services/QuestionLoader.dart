import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class QuestionLoader {
  // Remplace localhost par ton IP de PC si tu testes sur un vrai appareil
  static const String url = 'http://172.16.1.52:3000/questions';

  static Future<List<Question>> load() async {
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Question.fromJson(json)).toList();
    } else {
      throw Exception('Erreur chargement questions depuis le serveur');
    }
  }
}
