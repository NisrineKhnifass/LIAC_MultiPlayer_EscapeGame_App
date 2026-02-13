import 'dart:io';

enum QuestionType { texte, image, texteEtImage }
enum IndiceType { texte, image, texteEtImage }

class Question {
  final String id;
  
  // Question - on garde les mêmes noms
  final QuestionType typeQuestion;
  final String? enonceTexte;
  final String? enonceImagePath;
  File? enonceImage;
  
  final List<String> choix;
  final int bonneReponse;
  
  // Indice - on garde les mêmes noms
  final IndiceType typeIndice;
  final String? indiceTexte;
  final String? indiceImagePath;
  File? indiceImage;

  Question({
    required this.id,
    this.typeQuestion = QuestionType.texte,
    this.enonceTexte,
    this.enonceImagePath,
    this.enonceImage,
    required this.choix,
    required this.bonneReponse,
    this.typeIndice = IndiceType.texte,
    this.indiceTexte,
    this.indiceImagePath,
    this.indiceImage,
  });

  // Getters pour compatibilité avec l'ancien code
  String get enonce => enonceTexte ?? 'Question image';
  String get indice => indiceTexte ?? 'Indice image';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'typeQuestion': typeQuestion.index,
      'enonceTexte': enonceTexte,
      'enonceImagePath': enonceImagePath ?? enonceImage?.path,
      'choix': choix,
      'bonneReponse': bonneReponse,
      'typeIndice': typeIndice.index,
      'indiceTexte': indiceTexte,
      'indiceImagePath': indiceImagePath ?? indiceImage?.path,
    };
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    final question = Question(
      id: json['id'] as String,
      typeQuestion: json['typeQuestion'] != null 
          ? QuestionType.values[json['typeQuestion'] as int]
          : QuestionType.texte,
      enonceTexte: json['enonceTexte'] as String?,
      enonceImagePath: json['enonceImagePath'] as String?,
      choix: List<String>.from(json['choix'] as List),
      bonneReponse: json['bonneReponse'] as int,
      typeIndice: json['typeIndice'] != null
          ? IndiceType.values[json['typeIndice'] as int]
          : IndiceType.texte,
      indiceTexte: json['indiceTexte'] as String?,
      indiceImagePath: json['indiceImagePath'] as String?,
    );

    // Reconstruit les objets File depuis les chemins
    if (question.enonceImagePath != null) {
      question.enonceImage = File(question.enonceImagePath!);
    }
    if (question.indiceImagePath != null) {
      question.indiceImage = File(question.indiceImagePath!);
    }

    return question;
  }

  Question copyWith({
    String? id,
    QuestionType? typeQuestion,
    String? enonceTexte,
    String? enonceImagePath,
    File? enonceImage,
    List<String>? choix,
    int? bonneReponse,
    IndiceType? typeIndice,
    String? indiceTexte,
    String? indiceImagePath,
    File? indiceImage,
  }) {
    return Question(
      id: id ?? this.id,
      typeQuestion: typeQuestion ?? this.typeQuestion,
      enonceTexte: enonceTexte ?? this.enonceTexte,
      enonceImagePath: enonceImagePath ?? this.enonceImagePath,
      enonceImage: enonceImage ?? this.enonceImage,
      choix: choix ?? this.choix,
      bonneReponse: bonneReponse ?? this.bonneReponse,
      typeIndice: typeIndice ?? this.typeIndice,
      indiceTexte: indiceTexte ?? this.indiceTexte,
      indiceImagePath: indiceImagePath ?? this.indiceImagePath,
      indiceImage: indiceImage ?? this.indiceImage,
    );
  }

  @override
  String toString() {
    return 'Question(id: $id, typeQuestion: $typeQuestion, enonceTexte: $enonceTexte, choix: $choix, bonneReponse: $bonneReponse, typeIndice: $typeIndice, indiceTexte: $indiceTexte)';
  }
}