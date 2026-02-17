import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const String url = 'https://backend-green-grass-3790.fly.dev/questions';

  static Future<List<Question>> getQuestions() async {
    //final response = await http.get(Uri.parse(url));
    final now = DateTime.now().millisecondsSinceEpoch;
    final response = await http.get(Uri.parse('$url?timestamp=$now'));
    if (response.statusCode != 200) {
      throw Exception('Impossible de récupérer les questions');
    }
    final List<dynamic> data = jsonDecode(response.body);
    return data.map((json) => Question.fromJson(json)).toList();
  }

  static Future<Question> addQuestion(Question question) async {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(question.toJsonWithoutId()),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Impossible d\'ajouter la question');
    }
    return Question.fromJson(jsonDecode(response.body));
  }
}
