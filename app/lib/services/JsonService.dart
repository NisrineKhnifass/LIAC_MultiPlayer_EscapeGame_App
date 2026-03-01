import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const String baseUrl = 'http://localhost:3000';

  static Future<List<Question>> getQuestions() async {
    //  Récupérer le niveau du jour
    final niveauRes = await http.get(Uri.parse('$baseUrl/niveau-du-jour'));
    if (niveauRes.statusCode != 200) throw Exception('Impossible de récupérer le niveau du jour');
    final int niveau = jsonDecode(niveauRes.body)['niveau'] as int;

    //  Récupérer les questions du bon niveau
    final now = DateTime.now().millisecondsSinceEpoch;
    final response = await http.get(Uri.parse('$baseUrl/questions/niveau$niveau?timestamp=$now'));
    if (response.statusCode != 200) throw Exception('Impossible de récupérer les questions');

    final List<dynamic> data = jsonDecode(response.body);
    return data.map((json) => Question.fromJson(json)).toList();
  }

  static Future<Question> addQuestion(Question question) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(question.toJsonWithoutId()),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Impossible d\'ajouter la question');
    }
    return Question.fromJson(jsonDecode(response.body));
  }
}
