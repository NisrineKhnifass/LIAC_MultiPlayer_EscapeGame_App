import 'dart:io';
import 'dart:typed_data';

enum QuestionType { texte, image, texteEtImage }
enum IndiceType { texte, image, texteEtImage }

class Question {
  final String id;
  
  // Question
  final QuestionType typeQuestion;
  final String? enonceTexte;  // Changé de 'text' à 'enonceTexte'
  final String? enonceImagePath;  // Changé de 'textImagePath' à 'enonceImagePath'
  File? enonceImage;  // Changé de 'textImage' à 'enonceImage'
  Uint8List? enonceImageBytes; // Pour le web
  
  final List<String> choix;  // Changé de 'choices' à 'choix'
  final int bonneReponse;  // Changé de 'correctIndex' à 'bonneReponse'
  
  // Indice
  final IndiceType typeIndice;
  final String? indiceTexte;  // Changé de 'hint' à 'indiceTexte'
  final String? indiceImagePath;  // Changé de 'hintImagePath' à 'indiceImagePath'
  File? indiceImage;  // Changé de 'hintImage' à 'indiceImage'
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

  // Getters pour compatibilité (optionnel)
  String? get text => enonceTexte;
  String? get hint => indiceTexte;
  List<String> get choices => choix;
  int get correctIndex => bonneReponse;
  bool get hasTextImage => enonceImage != null || enonceImageBytes != null;
  bool get hasHintImage => indiceImage != null || indiceImageBytes != null;

  factory Question.fromJson(Map<String, dynamic> json) {
    final question = Question(
      id: json['id'] ?? '',
      typeQuestion: json['typeQuestion'] != null 
          ? QuestionType.values[json['typeQuestion'] as int]
          : QuestionType.texte,
      // Utiliser les noms du siteweb
      enonceTexte: json['enonceTexte'] ?? json['question'] ?? json['enonce'] ?? json['text'],
      enonceImagePath: json['enonceImagePath'] ?? json['questionImagePath'] ?? json['textImagePath'],
      choix: List<String>.from(json['choix'] ?? json['choices'] ?? json['choix'] ?? []),
      bonneReponse: json['bonneReponse'] ?? json['correctIndex'] ?? 0,
      typeIndice: json['typeIndice'] != null
          ? IndiceType.values[json['typeIndice'] as int]
          : IndiceType.texte,
      indiceTexte: json['indiceTexte'] ?? json['hint'] ?? json['indice'],
      indiceImagePath: json['indiceImagePath'] ?? json['hintImagePath'],
    );

    // Reconstruit les objets File depuis les chemins (pour mobile/desktop)
    if (question.enonceImagePath != null) {
      try {
        question.enonceImage = File(question.enonceImagePath!);
      } catch (e) {
        // Ignore si pas sur mobile/desktop
      }
    }
    if (question.indiceImagePath != null) {
      try {
        question.indiceImage = File(question.indiceImagePath!);
      } catch (e) {
        // Ignore si pas sur mobile/desktop
      }
    }

    return question;
  }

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

  Map<String, dynamic> toJsonWithoutId() {
    return {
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

  // Méthodes helper pour vérifier si on a une image
  bool get hasEnonceImage => enonceImage != null || enonceImageBytes != null;
  bool get hasIndiceImage => indiceImage != null || indiceImageBytes != null;
}