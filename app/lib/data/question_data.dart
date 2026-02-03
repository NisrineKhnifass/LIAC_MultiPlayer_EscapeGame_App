import '../models/question.dart';

final List<Question> questionData = [
  Question(
    id: "Q1",  
    text: "Quelle est la capitale de la France ?",
    choices: ["Paris", "Lyon", "Marseille", "Toulouse"],
    correctIndex: 0,
    hint: "Indice : la prochaine question se trouve dans la salle 202.",
  ),
  Question(
    id: "Q2",
    text: "Combien de continents y a-t-il sur Terre ?",
    choices: ["5", "6", "7", "8"],
    correctIndex: 2,
    hint: "Indice : la prochaine question se trouve dans la salle 203.",
  ),
  Question(
    id: "Q3",
    text: "Quel est le plus grand océan du monde ?",
    choices: ["Atlantique", "Indien", "Pacifique", "Arctique"],
    correctIndex: 2,
    hint: "Indice : la prochaine question se trouve dans la salle 204.",
  ),
  Question(
    id: "Q4",
    text: "Qui a peint la Joconde ?",
    choices: ["Picasso", "Van Gogh", "Léonard de Vinci", "Monet"],
    correctIndex: 2,
    hint: "Indice : la prochaine question se trouve dans la salle 205.",
  ),
  Question(
    id: "Q5",
    text: "En quelle année a eu lieu la Révolution française ?",
    choices: ["1789", "1799", "1815", "1848"],
    correctIndex: 0,
    hint: "Indice : Bravo ! Vous avez terminé le jeu.",
  ),
];