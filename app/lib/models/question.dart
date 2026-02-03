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
      text: json['question'] ?? json['text'] ?? '',  
      choices: json['choices'] != null 
          ? List<String>.from(json['choices']) 
          : [],  
      correctIndex: json['correctIndex'] ?? 0,  
      hint: json['hint'] ?? '',  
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
}