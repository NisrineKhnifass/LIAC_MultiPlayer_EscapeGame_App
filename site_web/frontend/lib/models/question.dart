import 'dart:io';

enum QuestionType { text, image, textAndImage }
enum IndiceType { text, image, textAndImage }

class Question {
  final String id;

  final QuestionType typeQuestion;
  final String? questionText;
  final String? questionImageUrl;
  File? questionImage;
  final List<String> choices;
  final int correctAnswer;

  final IndiceType typeIndice;
  final String? hintText;
  final String? hintImageUrl;
  File? hintImage;

  Question({
    required this.id,
    this.typeQuestion = QuestionType.text,
    this.questionText,
    this.questionImageUrl,
    this.questionImage,
    required this.choices,
    required this.correctAnswer,
    this.typeIndice = IndiceType.text,
    this.hintText,
    this.hintImageUrl,
    this.hintImage,
  });

  String get statement => questionText ?? 'Question image';
  String get hint => hintText ?? 'Indice image';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'typeQuestion': typeQuestion.index,
      'enonceTexte': questionText,
      'enonceImageUrl': questionImageUrl,
      'choix': choices,
      'bonneReponse': correctAnswer,
      'typeIndice': typeIndice.index,
      'indiceTexte': hintText,
      'indiceImageUrl': hintImageUrl,
    };
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      typeQuestion: json['typeQuestion'] != null
          ? QuestionType.values[json['typeQuestion'] as int]
          : QuestionType.text,
      questionText: json['enonceTexte'] as String?,
      questionImageUrl: json['enonceImageUrl'] as String?,
      questionImage: null,
      choices: List<String>.from(json['choix'] as List),
      correctAnswer: json['bonneReponse'] as int,
      typeIndice: json['typeIndice'] != null
          ? IndiceType.values[json['typeIndice'] as int]
          : IndiceType.text,
      hintText: json['indiceTexte'] as String?,
      hintImageUrl: json['indiceImageUrl'] as String?,
    );
  }

  Question copyWith({
    String? id,
    QuestionType? typeQuestion,
    String? questionText,
    String? questionImageUrl,
    File? questionImage,
    List<String>? choices,
    int? correctAnswer,
    IndiceType? typeIndice,
    String? hintText,
    String? hintImageUrl,
    File? hintImage,
  }) {
    return Question(
      id: id ?? this.id,
      typeQuestion: typeQuestion ?? this.typeQuestion,
      questionText: questionText ?? this.questionText,
      questionImageUrl: questionImageUrl ?? this.questionImageUrl,
      questionImage: questionImage ?? this.questionImage,
      choices: choices ?? this.choices,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      typeIndice: typeIndice ?? this.typeIndice,
      hintText: hintText ?? this.hintText,
      hintImageUrl: hintImageUrl ?? this.hintImageUrl,
      hintImage: hintImage ?? this.hintImage,
    );
  }

  @override
  String toString() {
    return 'Question(id: $id, typeQuestion: $typeQuestion, questionText: $questionText, questionImageUrl: $questionImageUrl, choices: $choices, correctAnswer: $correctAnswer, typeIndice: $typeIndice, hintText: $hintText, hintImageUrl: $hintImageUrl)';
  }
}
