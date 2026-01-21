import '../models/question.dart';

final List<Question> questions = [
  Question(
    id: "Q1",
    text: "Quel est le surnom du club ?",
    choices: ["Les Dragons", "Les Vikings", "Les Guerriers", "Les Loups"],
    correctIndex: 1,
  ),
  Question(
    id: "Q2",
    text: "Dans quelle ville joue le club ?",
    choices: ["Rouen", "Caen", "Le Havre", "Amiens"],
    correctIndex: 1,
  ),
];
