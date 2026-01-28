class Question {
  final String id;
  final String text; 
  final List<String> choices;
  final int correctIndex;

  Question({
    required this.id,
    required this.text,
    required this.choices,
    required this.correctIndex,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'],
      text: json['question'], // <-- ici on map le champ "question" du JSON vers "text"
      choices: List<String>.from(json['choices']),
      correctIndex: json['correctIndex'],
    );
  }
}
