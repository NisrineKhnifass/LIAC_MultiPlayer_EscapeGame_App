import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';
import 'game_timer_service.dart';


class JsonService {
  static const String baseUrl = 'http://localhost:3000';

  // Mettre à jour la progression de l'équipe
  static Future<void> updateProgress({
    required String pin,
    required int zone,
    required String statut,
    required List<String> indicesRecuperes,
  }) async {
    await http.patch(
      Uri.parse('$baseUrl/teams/$pin/progress'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'zone': zone,
        'statut': statut,
        'indicesRecuperes': indicesRecuperes,
        'timerSeconds': GameTimerService().seconds, 

      }),
    );
  }
  // Récupérer toutes les équipes pour le dashboard
  static Future<List<dynamic>> getAllTeams() async {
    final response = await http.get(Uri.parse('$baseUrl/teams'));
    if (response.statusCode != 200) throw Exception('Erreur');
    return jsonDecode(response.body) as List<dynamic>;
  }

  // Récupérer le statut du jeu (config + stats)
  static Future<Map<String, dynamic>> getGameStatus() async {
    final response = await http.get(Uri.parse('$baseUrl/game/status'));
    if (response.statusCode != 200) throw Exception('Erreur');
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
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
