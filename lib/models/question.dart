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
}
