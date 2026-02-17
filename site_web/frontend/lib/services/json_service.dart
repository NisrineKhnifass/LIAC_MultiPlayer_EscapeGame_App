import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/question.dart';

class JsonService {
  static const String url = 'https://backend-green-grass-3790.fly.dev/questions';

  // Ajouter une question - adapté au format backend + Cloudinary
  static Future<void> saveQuestion(Question question) async {
    // Construction du body selon le type de question
    final Map<String, dynamic> body = {
      'typeQuestion': question.typeQuestion.index,
      'typeIndice': question.typeIndice.index,
      'choices': question.choix,
      'correctIndex': question.bonneReponse,
    };

    // Ajouter l'énoncé (texte ou URL image)
    if (question.typeQuestion == QuestionType.texte || 
        question.typeQuestion == QuestionType.texteEtImage) {
      body['question'] = question.enonceTexte;
    }
    if (question.typeQuestion == QuestionType.image || 
        question.typeQuestion == QuestionType.texteEtImage) {
      body['enonceImageUrl'] = question.enonceImageUrl;
    }

    // Ajouter l'indice (texte ou URL image)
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
      throw Exception('Impossible de sauvegarder la question: ${response.body}');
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
      return data.map((json) {
        return Question(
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
        );
      }).toList();
    } catch (e) {
      print('Erreur getQuestions: $e');
      rethrow;
    }
  }
}