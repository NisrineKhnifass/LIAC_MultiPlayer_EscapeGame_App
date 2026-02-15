import 'dart:io';

enum QuestionType { texte, image, texteEtImage }
enum IndiceType { texte, image, texteEtImage }

class Question {
  final String id;
  
  // Question
  final QuestionType typeQuestion;
  final String? text;
  final String? textImageUrl;  // ⬅️ UNIQUEMENT URL
  
  final List<String> choices;
  final int correctIndex;
  
  // Indice
  final IndiceType typeIndice;
  final String? hint;
  final String? hintImageUrl;  // ⬅️ UNIQUEMENT URL

  Question({
    required this.id,
    this.typeQuestion = QuestionType.texte,
    this.text,
    this.textImageUrl,
    required this.choices,
    required this.correctIndex,
    this.typeIndice = IndiceType.texte,
    this.hint,
    this.hintImageUrl,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] ?? '',
      typeQuestion: json['typeQuestion'] != null 
          ? QuestionType.values[json['typeQuestion'] as int]
          : QuestionType.texte,
      text: json['question'] ?? json['enonce'] ?? json['text'] ?? json['enonceTexte'],
      textImageUrl: json['enonceImageUrl'] ?? json['questionImageUrl'] ?? json['textImageUrl'],
      choices: List<String>.from(json['choices'] ?? json['choix'] ?? []),
      correctIndex: json['correctIndex'] ?? json['bonneReponse'] ?? 0,
      typeIndice: json['typeIndice'] != null
          ? IndiceType.values[json['typeIndice'] as int]
          : IndiceType.texte,
      hint: json['hint'] ?? json['indice'] ?? json['indiceTexte'],
      hintImageUrl: json['indiceImageUrl'] ?? json['hintImageUrl'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'typeQuestion': typeQuestion.index,
      'question': text,
      'enonceImageUrl': textImageUrl,
      'choices': choices,
      'correctIndex': correctIndex,
      'typeIndice': typeIndice.index,
      'hint': hint,
      'indiceImageUrl': hintImageUrl,
    };
  }

  Map<String, dynamic> toJsonWithoutId() {
    return {
      'typeQuestion': typeQuestion.index,
      'question': text,
      'enonceImageUrl': textImageUrl,
      'choices': choices,
      'correctIndex': correctIndex,
      'typeIndice': typeIndice.index,
      'hint': hint,
      'indiceImageUrl': hintImageUrl,
    };
  }

  bool get hasTextImage => textImageUrl != null;
  bool get hasHintImage => hintImageUrl != null;
}