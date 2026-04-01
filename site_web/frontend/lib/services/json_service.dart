import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const bool _isLocal = true; // ← false pour prod
  static const String baseUrl = _isLocal
      ? 'http://localhost:3000'
      : 'https://backend-green-grass-3790.fly.dev';
  static const String url = '$baseUrl/questions';

  static Future<int> getDailyLevel() async {
    final response = await http.get(Uri.parse('$baseUrl/niveau-du-jour'));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['niveau'] as int;
    }
    return 1;
  }

  static Future<void> setDailyLevel(int level) async {
    await http.post(
      Uri.parse('$baseUrl/niveau-du-jour'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'niveau': level}),
    );
  }

  static Future<List<Question>> getQuestions({int level = 1}) async {
    try {
      final response = await http.get(Uri.parse('$url/niveau$level'));
      if (response.statusCode != 200) {
        throw Exception('Impossible de récupérer les questions');
      }
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Question(
        id: json['id'] as String,
        typeQuestion: json['typeQuestion'] != null
            ? QuestionType.values[json['typeQuestion'] as int]
            : QuestionType.text,
        questionText: json['question'] as String?,
        questionImageUrl: json['enonceImageUrl'] as String?,
        questionImage: null,
        choices: List<String>.from(json['choices'] as List),
        correctAnswer: json['correctIndex'] as int,
        typeIndice: json['typeIndice'] != null
            ? IndiceType.values[json['typeIndice'] as int]
            : IndiceType.text,
        hintText: json['hint'] as String?,
        hintImageUrl: json['indiceImageUrl'] as String?,
        hintImage: null,
      )).toList();
    } catch (e) {
      print('Erreur getQuestions: $e');
      rethrow;
    }
  }

  static Future<void> saveQuestion(Question question, {int level = 1}) async {
    final Map<String, dynamic> body = {
      'niveau': 'niveau$level',
      'typeQuestion': question.typeQuestion.index,
      'typeIndice': question.typeIndice.index,
      'choices': question.choices,
      'correctIndex': question.correctAnswer,
    };

    if (question.typeQuestion == QuestionType.text ||
        question.typeQuestion == QuestionType.textAndImage) {
      body['question'] = question.questionText;
    }
    if (question.typeQuestion == QuestionType.image ||
        question.typeQuestion == QuestionType.textAndImage) {
      body['enonceImageUrl'] = question.questionImageUrl;
    }
    if (question.typeIndice == IndiceType.text ||
        question.typeIndice == IndiceType.textAndImage) {
      body['hint'] = question.hintText;
    }
    if (question.typeIndice == IndiceType.image ||
        question.typeIndice == IndiceType.textAndImage) {
      body['indiceImageUrl'] = question.hintImageUrl;
    }

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Impossible de sauvegarder: ${response.body}');
    }
  }

  static Future<void> deleteQuestion(String id, {int level = 1}) async {
    final response = await http.delete(
      Uri.parse('$url/niveau$level/$id'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode != 200) {
      throw Exception('Impossible de supprimer la question');
    }
  }
}