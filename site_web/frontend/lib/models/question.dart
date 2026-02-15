import 'dart:io';

enum QuestionType { texte, image, texteEtImage }
enum IndiceType { texte, image, texteEtImage }

class Question {
  final String id;
  
  // Question
  final QuestionType typeQuestion;
  final String? enonceTexte;
  final String? enonceImageUrl;  // ⬅️ NOUVEAU : URL Cloudinary
  File? enonceImage;  // Gardé pour compatibilité locale
  final List<String> choix;
  final int bonneReponse;
  
  // Indice
  final IndiceType typeIndice;
  final String? indiceTexte;
  final String? indiceImageUrl;  // ⬅️ NOUVEAU : URL Cloudinary
  File? indiceImage;  // Gardé pour compatibilité locale

  Question({
    required this.id,
    this.typeQuestion = QuestionType.texte,
    this.enonceTexte,
    this.enonceImageUrl,
    this.enonceImage,
    required this.choix,
    required this.bonneReponse,
    this.typeIndice = IndiceType.texte,
    this.indiceTexte,
    this.indiceImageUrl,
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
      'enonceImageUrl': enonceImageUrl,  // ⬅️ URL au lieu de base64
      'choix': choix,
      'bonneReponse': bonneReponse,
      'typeIndice': typeIndice.index,
      'indiceTexte': indiceTexte,
      'indiceImageUrl': indiceImageUrl,  // ⬅️ URL au lieu de base64
    };
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      typeQuestion: json['typeQuestion'] != null 
          ? QuestionType.values[json['typeQuestion'] as int]
          : QuestionType.texte,
      enonceTexte: json['enonceTexte'] as String?,
      enonceImageUrl: json['enonceImageUrl'] as String?,  // ⬅️ Lit l'URL
      choix: List<String>.from(json['choix'] as List),
      bonneReponse: json['bonneReponse'] as int,
      typeIndice: json['typeIndice'] != null
          ? IndiceType.values[json['typeIndice'] as int]
          : IndiceType.texte,
      indiceTexte: json['indiceTexte'] as String?,
      indiceImageUrl: json['indiceImageUrl'] as String?,  // ⬅️ Lit l'URL
    );
  }

  Question copyWith({
    String? id,
    QuestionType? typeQuestion,
    String? enonceTexte,
    String? enonceImageUrl,
    File? enonceImage,
    List<String>? choix,
    int? bonneReponse,
    IndiceType? typeIndice,
    String? indiceTexte,
    String? indiceImageUrl,
    File? indiceImage,
  }) {
    return Question(
      id: id ?? this.id,
      typeQuestion: typeQuestion ?? this.typeQuestion,
      enonceTexte: enonceTexte ?? this.enonceTexte,
      enonceImageUrl: enonceImageUrl ?? this.enonceImageUrl,
      enonceImage: enonceImage ?? this.enonceImage,
      choix: choix ?? this.choix,
      bonneReponse: bonneReponse ?? this.bonneReponse,
      typeIndice: typeIndice ?? this.typeIndice,
      indiceTexte: indiceTexte ?? this.indiceTexte,
      indiceImageUrl: indiceImageUrl ?? this.indiceImageUrl,
      indiceImage: indiceImage ?? this.indiceImage,
    );
  }

  @override
  String toString() {
    return 'Question(id: $id, typeQuestion: $typeQuestion, enonceTexte: $enonceTexte, enonceImageUrl: $enonceImageUrl, choix: $choix, bonneReponse: $bonneReponse, typeIndice: $typeIndice, indiceTexte: $indiceTexte, indiceImageUrl: $indiceImageUrl)';
  }
}