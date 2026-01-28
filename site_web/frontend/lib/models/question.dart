class Question {
  final String id;
  final String enonce;
  final List<String> choix;
  final int bonneReponse;
  final String indice;

  Question({
    required this.id,
    required this.enonce,
    required this.choix,
    required this.bonneReponse,
    required this.indice,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'enonce': enonce,
      'choix': choix,
      'bonneReponse': bonneReponse,
      'indice': indice,
    };
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      enonce: json['enonce'] as String,
      choix: List<String>.from(json['choix'] as List),
      bonneReponse: json['bonneReponse'] as int,
      indice: json['indice'] as String,
    );
  }

  Question copyWith({
    String? id,
    String? enonce,
    List<String>? choix,
    int? bonneReponse,
    String? indice,
  }) {
    return Question(
      id: id ?? this.id,
      enonce: enonce ?? this.enonce,
      choix: choix ?? this.choix,
      bonneReponse: bonneReponse ?? this.bonneReponse,
      indice: indice ?? this.indice,
    );
  }

  @override
  String toString() {
    return 'Question(id: $id, enonce: $enonce, choix: $choix, bonneReponse: $bonneReponse, indice: $indice)';
  }
}