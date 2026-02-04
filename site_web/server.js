const express = require('express');
const fs = require('fs');
const path = require('path'); // pour gérer correctement les chemins
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

// Chemin vers questions.json dans backend/data
const questionsPath = path.join(__dirname, 'backend', 'data', 'questions.json');

app.get('/questions', (req, res) => {
    try {
        const questions = JSON.parse(fs.readFileSync(questionsPath, 'utf-8'));
        res.json(questions);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Impossible de lire les questions' });
    }
});

app.post("/questions", (req, res) => {
  try {
    const data = JSON.parse(fs.readFileSync(questionsPath, "utf-8"));

    const newQuestion = req.body;

    // auto ID
    const nextId = "Q" + (data.length + 1);
    newQuestion.id = nextId;

    data.push(newQuestion);

    fs.writeFileSync(questionsPath, JSON.stringify(data, null, 2));

    res.status(200).json(newQuestion);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Erreur serveur" });
  }
});

const PORT = 3000;
app.listen(PORT, () => console.log(`Server running on http://localhost:${PORT}`));
