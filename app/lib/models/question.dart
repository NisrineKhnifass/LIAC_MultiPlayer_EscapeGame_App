class Question {
  final String id;
  final String text;
  final List<String> choices;
  final int correctIndex;
  final String hint;

  Question({
    required this.id,
    required this.text,
    required this.choices,
    required this.correctIndex,
    required this.hint,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] ?? '',
      text: json['question'] ?? json['enonce'] ?? '', // supporte les deux formats
      choices: List<String>.from(json['choices'] ?? json['choix'] ?? []),
      correctIndex: json['correctIndex'] ?? json['bonneReponse'] ?? 0,
      hint: json['hint'] ?? json['indice'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': text,
      'choices': choices,
      'correctIndex': correctIndex,
      'hint': hint,
    };
  }

  Map<String, dynamic> toJsonWithoutId() {
    return {
      'question': text,
      'choices': choices,
      'correctIndex': correctIndex,
      'hint': hint,
    };
  }
}
