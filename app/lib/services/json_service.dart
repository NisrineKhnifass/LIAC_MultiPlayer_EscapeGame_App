import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const bool _isLocal = true; // ← false pour prod
  static const String _baseUrl = _isLocal
      ? 'http://localhost:3000'
      : 'https://backend-green-grass-3790.fly.dev';

  static Future<void> updateProgress({
    required String pin,
    required int zone,
    required String status,
    required List<String> collectedClues,
    required int timerSeconds,
  }) async {
    await http.patch(
      Uri.parse("$_baseUrl/teams/$pin/progress"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'zone': zone,
        'status': status,
        'collectedClues': collectedClues,
        'timerSeconds': timerSeconds,
      }),
    );
  }

  static Future<List<dynamic>> getAllTeams() async {
    final response = await http.get(Uri.parse("$_baseUrl/teams"));
    if (response.statusCode != 200) throw Exception('Failed to load teams');
    return jsonDecode(response.body) as List<dynamic>;
  }

  static Future<Map<String, dynamic>> getGameStatus() async {
    final response = await http.get(Uri.parse("$_baseUrl/game/status"));
    if (response.statusCode != 200) throw Exception('Failed to load game status');
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static Future<List<Question>> getQuestions() async {
    final levelResponse = await http.get(Uri.parse("$_baseUrl/niveau-du-jour"));
    if (levelResponse.statusCode != 200) throw Exception('Failed to load daily level');
    final int level = jsonDecode(levelResponse.body)['niveau'] as int;

    final now = DateTime.now().millisecondsSinceEpoch;
    final response = await http.get(Uri.parse("$_baseUrl/questions/niveau$level?timestamp=$now"));
    if (response.statusCode != 200) throw Exception('Failed to load questions');

    return (jsonDecode(response.body) as List<dynamic>)
        .map((json) => Question.fromJson(json))
        .toList();
  }

  static Future<Question> addQuestion(Question question) async {
    final response = await http.post(
      Uri.parse("$_baseUrl/questions"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(question.toJsonWithoutId()),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to add question');
    }
    return Question.fromJson(jsonDecode(response.body));
  }
}