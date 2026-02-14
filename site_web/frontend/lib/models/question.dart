import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

enum QuestionType { texte, image, texteEtImage }
enum IndiceType { texte, image, texteEtImage }

class Question {
  final String id;
  
  // Question
  final QuestionType typeQuestion;
  final String? enonceTexte;
  final String? enonceImagePath;
  File? enonceImage;
  Uint8List? enonceImageBytes; // Pour le web
  
  final List<String> choix;
  final int bonneReponse;
  
  // Indice
  final IndiceType typeIndice;
  final String? indiceTexte;
  final String? indiceImagePath;
  File? indiceImage;
  Uint8List? indiceImageBytes; // Pour le web

  Question({
    required this.id,
    this.typeQuestion = QuestionType.texte,
    this.enonceTexte,
    this.enonceImagePath,
    this.enonceImage,
    this.enonceImageBytes,
    required this.choix,
    required this.bonneReponse,
    this.typeIndice = IndiceType.texte,
    this.indiceTexte,
    this.indiceImagePath,
    this.indiceImage,
    this.indiceImageBytes,
  });

  // Getters pour compatibilité avec l'ancien code
  String get enonce => enonceTexte ?? 'Question image';
  String get indice => indiceTexte ?? 'Indice image';

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {
      'id': id,
      'typeQuestion': typeQuestion.index,
      'enonceTexte': enonceTexte,
      'choix': choix,
      'bonneReponse': bonneReponse,
      'typeIndice': typeIndice.index,
      'indiceTexte': indiceTexte,
    };

    // Ajouter base64 si disponible (priorité)
    if (enonceImageBytes != null) {
      json['enonceImageBase64'] = base64Encode(enonceImageBytes!);
    } else if (enonceImagePath != null) {
      json['enonceImagePath'] = enonceImagePath;
    }

    if (indiceImageBytes != null) {
      json['indiceImageBase64'] = base64Encode(indiceImageBytes!);
    } else if (indiceImagePath != null) {
      json['indiceImagePath'] = indiceImagePath;
    }

    return json;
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

    // Convertir base64 en bytes (priorité)
    if (json['enonceImageBase64'] != null && json['enonceImageBase64'] != '') {
      try {
        String base64String = json['enonceImageBase64'];
        if (base64String.contains(',')) {
          base64String = base64String.split(',').last;
        }
        question.enonceImageBytes = base64Decode(base64String);
      } catch (e) {
        print('Erreur décodage image question : $e');
      }
    }
    
    if (json['indiceImageBase64'] != null && json['indiceImageBase64'] != '') {
      try {
        String base64String = json['indiceImageBase64'];
        if (base64String.contains(',')) {
          base64String = base64String.split(',').last;
        }
        question.indiceImageBytes = base64Decode(base64String);
      } catch (e) {
        print('Erreur décodage image indice : $e');
      }
    }

    // Fallback : Reconstruit les objets File depuis les chemins
    if (question.enonceImageBytes == null && question.enonceImagePath != null) {
      try {
        question.enonceImage = File(question.enonceImagePath!);
      } catch (e) {
        // Ignore si pas possible
      }
    }
    
    if (question.indiceImageBytes == null && question.indiceImagePath != null) {
      try {
        question.indiceImage = File(question.indiceImagePath!);
      } catch (e) {
        // Ignore si pas possible
      }
    }

    return question;
  }

  Question copyWith({
    String? id,
    QuestionType? typeQuestion,
    String? enonceTexte,
    String? enonceImagePath,
    File? enonceImage,
    Uint8List? enonceImageBytes,
    List<String>? choix,
    int? bonneReponse,
    IndiceType? typeIndice,
    String? indiceTexte,
    String? indiceImagePath,
    File? indiceImage,
    Uint8List? indiceImageBytes,
  }) {
    return Question(
      id: id ?? this.id,
      typeQuestion: typeQuestion ?? this.typeQuestion,
      enonceTexte: enonceTexte ?? this.enonceTexte,
      enonceImagePath: enonceImagePath ?? this.enonceImagePath,
      enonceImage: enonceImage ?? this.enonceImage,
      enonceImageBytes: enonceImageBytes ?? this.enonceImageBytes,
      choix: choix ?? this.choix,
      bonneReponse: bonneReponse ?? this.bonneReponse,
      typeIndice: typeIndice ?? this.typeIndice,
      indiceTexte: indiceTexte ?? this.indiceTexte,
      indiceImagePath: indiceImagePath ?? this.indiceImagePath,
      indiceImage: indiceImage ?? this.indiceImage,
      indiceImageBytes: indiceImageBytes ?? this.indiceImageBytes,
    );
  }

  @override
  String toString() {
    return 'Question(id: $id, typeQuestion: $typeQuestion, enonceTexte: $enonceTexte, choix: $choix, bonneReponse: $bonneReponse, typeIndice: $typeIndice, indiceTexte: $indiceTexte)';
  }
}