import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const String baseUrl = 'http://localhost:3000';
  static const String url = '$baseUrl/questions';

  // 🔹 Récupérer le niveau du jour
  static Future<int> getNiveauDuJour() async {
    final response = await http.get(Uri.parse('$baseUrl/niveau-du-jour'));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['niveau'] as int;
    }
    return 1;
  }

  // 🔹 Changer le niveau du jour
  static Future<void> setNiveauDuJour(int niveau) async {
    await http.post(
      Uri.parse('$baseUrl/niveau-du-jour'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'niveau': niveau}),
    );
  }

  // 🔹 Récupérer les questions d'un niveau spécifique
  static Future<List<Question>> getQuestions({int niveau = 1}) async {
    try {
      final response = await http.get(Uri.parse('$url/niveau$niveau'));
      if (response.statusCode != 200) {
        throw Exception('Impossible de récupérer les questions');
      }
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Question(
        id: json['id'] as String,
        typeQuestion: json['typeQuestion'] != null
            ? QuestionType.values[json['typeQuestion'] as int]
            : QuestionType.texte,
        enonceTexte: json['question'] as String?,
        enonceImageUrl: json['enonceImageUrl'] as String?,
        enonceImage: null,
        choix: List<String>.from(json['choices'] as List),
        bonneReponse: json['correctIndex'] as int,
        typeIndice: json['typeIndice'] != null
            ? IndiceType.values[json['typeIndice'] as int]
            : IndiceType.texte,
        indiceTexte: json['hint'] as String?,
        indiceImageUrl: json['indiceImageUrl'] as String?,
        indiceImage: null,
      )).toList();
    } catch (e) {
      print('Erreur getQuestions: $e');
      rethrow;
    }
  }

  // 🔹 Ajouter une question avec niveau
  static Future<void> saveQuestion(Question question, {int niveau = 1}) async {
    final Map<String, dynamic> body = {
      'niveau': 'niveau$niveau',
      'typeQuestion': question.typeQuestion.index,
      'typeIndice': question.typeIndice.index,
      'choices': question.choix,
      'correctIndex': question.bonneReponse,
    };

    if (question.typeQuestion == QuestionType.texte ||
        question.typeQuestion == QuestionType.texteEtImage) {
      body['question'] = question.enonceTexte;
    }
    if (question.typeQuestion == QuestionType.image ||
        question.typeQuestion == QuestionType.texteEtImage) {
      body['enonceImageUrl'] = question.enonceImageUrl;
    }
    if (question.typeIndice == IndiceType.texte ||
        question.typeIndice == IndiceType.texteEtImage) {
      body['hint'] = question.indiceTexte;
    }
    if (question.typeIndice == IndiceType.image ||
        question.typeIndice == IndiceType.texteEtImage) {
      body['indiceImageUrl'] = question.indiceImageUrl;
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

  // 🔹 Supprimer une question avec niveau
  static Future<void> deleteQuestion(String id, {int niveau = 1}) async {
    final response = await http.delete(
      Uri.parse('$url/niveau$niveau/$id'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode != 200) {
      throw Exception('Impossible de supprimer la question');
    }
  }
}