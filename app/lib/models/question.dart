import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';

enum QuestionType { texte, image, texteEtImage }
enum IndiceType { texte, image, texteEtImage }

class Question {
  final String id;
  
  // Question
  final QuestionType typeQuestion;
  final String? text;
  final String? textImagePath;
  File? textImage;
  Uint8List? textImageBytes;
  
  final List<String> choices;
  final int correctIndex;
  
  // Indice
  final IndiceType typeIndice;
  final String? hint;
  final String? hintImagePath;
  File? hintImage;
  Uint8List? hintImageBytes;

  Question({
    required this.id,
    this.typeQuestion = QuestionType.texte,
    this.text,
    this.textImagePath,
    this.textImage,
    this.textImageBytes,
    required this.choices,
    required this.correctIndex,
    this.typeIndice = IndiceType.texte,
    this.hint,
    this.hintImagePath,
    this.hintImage,
    this.hintImageBytes,
  });



factory Question.fromJson(Map<String, dynamic> json) {
  final question = Question(
    id: json['id'] ?? '',
    typeQuestion: json['typeQuestion'] != null 
        ? QuestionType.values[json['typeQuestion'] as int]
        : QuestionType.texte,
    text: json['question'] ?? json['enonce'] ?? json['text'] ?? json['enonceTexte'],
    textImagePath: json['questionImagePath'] ?? json['enonceImagePath'] ?? json['textImagePath'],
    choices: List<String>.from(json['choices'] ?? json['choix'] ?? []),
    correctIndex: json['correctIndex'] ?? json['bonneReponse'] ?? 0,
    typeIndice: json['typeIndice'] != null
        ? IndiceType.values[json['typeIndice'] as int]
        : IndiceType.texte,
    hint: json['hint'] ?? json['indice'] ?? json['indiceTexte'],
    hintImagePath: json['hintImagePath'] ?? json['indiceImagePath'],
  );

  // Convertir base64 en bytes (priorité sur les paths)
  if (json['enonceImageBase64'] != null && json['enonceImageBase64'] != '') {
    try {
      String base64String = json['enonceImageBase64'];
      // Enlever le préfixe data:image/...;base64, si présent
      if (base64String.contains(',')) {
        base64String = base64String.split(',').last;
      }
      question.textImageBytes = base64Decode(base64String);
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
      question.hintImageBytes = base64Decode(base64String);
    } catch (e) {
      print('Erreur décodage image indice : $e');
    }
  }

  // Fallback : Reconstruit les objets File depuis les chemins (pour mobile/desktop)
  // Seulement si pas de base64
  if (question.textImageBytes == null && question.textImagePath != null) {
    try {
      question.textImage = File(question.textImagePath!);
    } catch (e) {
      // Ignore si pas sur mobile/desktop
    }
  }
  
  if (question.hintImageBytes == null && question.hintImagePath != null) {
    try {
      question.hintImage = File(question.hintImagePath!);
    } catch (e) {
      // Ignore si pas sur mobile/desktop
    }
  }

  return question;
}

Map<String, dynamic> toJson() {
  Map<String, dynamic> json = {
    'id': id,
    'typeQuestion': typeQuestion.index,
    'question': text,
    'choices': choices,
    'correctIndex': correctIndex,
    'typeIndice': typeIndice.index,
    'hint': hint,
  };

  // Ajouter base64 si disponible
  if (textImageBytes != null) {
    json['enonceImageBase64'] = base64Encode(textImageBytes!);
  } else if (textImagePath != null) {
    json['questionImagePath'] = textImagePath;
  }

  if (hintImageBytes != null) {
    json['indiceImageBase64'] = base64Encode(hintImageBytes!);
  } else if (hintImagePath != null) {
    json['hintImagePath'] = hintImagePath;
  }

  return json;
}

Map<String, dynamic> toJsonWithoutId() {
  Map<String, dynamic> json = {
    'typeQuestion': typeQuestion.index,
    'question': text,
    'choices': choices,
    'correctIndex': correctIndex,
    'typeIndice': typeIndice.index,
    'hint': hint,
  };

  // Ajouter base64 si disponible
  if (textImageBytes != null) {
    json['enonceImageBase64'] = base64Encode(textImageBytes!);
  } else if (textImagePath != null) {
    json['questionImagePath'] = textImagePath;
  }

  if (hintImageBytes != null) {
    json['indiceImageBase64'] = base64Encode(hintImageBytes!);
  } else if (hintImagePath != null) {
    json['hintImagePath'] = hintImagePath;
  }

  return json;
}

  // Méthode helper pour vérifier si on a une image pour la question
  bool get hasTextImage => textImage != null || textImageBytes != null;
  
  // Méthode helper pour vérifier si on a une image pour l'indice
  bool get hasHintImage => hintImage != null || hintImageBytes != null;
}