const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

const DATA_FILE = path.join(__dirname, '../data/questions.json');

// Lire les questions, avec structure par niveau
async function readQuestions() {
  try {
    const data = await fs.readFile(DATA_FILE, 'utf8');
    return JSON.parse(data);
  } catch (error) {
    console.log('⚠️ Fichier questions.json non trouvé, création...');
    // Créer le fichier avec structure vide par niveau
    await fs.mkdir(path.dirname(DATA_FILE), { recursive: true });
    const emptyData = { niveau1: [], niveau2: [] };
    await fs.writeFile(DATA_FILE, JSON.stringify(emptyData, null, 2), 'utf8');
    return emptyData;
  }
}

async function writeQuestions(questions) {
  await fs.writeFile(DATA_FILE, JSON.stringify(questions, null, 2), 'utf8');
  console.log('✅ Questions sauvegardées dans:', DATA_FILE);
}

// 🔹 Routes pour récupérer les questions par niveau
router.get('/niveau1', async (req, res) => {
  try {
    const questions = await readQuestions();
    res.json(questions.niveau1 || []);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

router.get('/niveau2', async (req, res) => {
  try {
    const questions = await readQuestions();
    res.json(questions.niveau2 || []);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// 🔹 Récupérer une question par ID et niveau
router.get('/:niveau/:id', async (req, res) => {
  try {
    const { niveau, id } = req.params;
    const questions = await readQuestions();
    const question = (questions[niveau] || []).find(q => q.id === id);
    if (!question) return res.status(404).json({ error: 'Not found' });
    res.json(question);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// 🔹 Ajouter une question avec niveau
router.post('/', async (req, res) => {
  try {
    const { niveau, typeQuestion, question, enonceImageUrl, choices, correctIndex, typeIndice, hint, indiceImageUrl } = req.body;

    if (!niveau || !choices || correctIndex === undefined) {
      return res.status(400).json({ error: 'Invalid data: niveau, choices and correctIndex required' });
    }

    const questions = await readQuestions();
    if (!questions[niveau]) questions[niveau] = [];

    const maxId = questions[niveau].reduce((max, q) => {
      const num = parseInt(q.id.replace('Q', ''));
      return num > max ? num : max;
    }, 0);

    const newQuestion = {
      id: `Q${maxId + 1}`,
      typeQuestion: typeQuestion || 0,
      question: question || null,
      enonceImageUrl: enonceImageUrl || null,
      choices,
      correctIndex,
      typeIndice: typeIndice || 0,
      hint: hint || null,
      indiceImageUrl: indiceImageUrl || null
    };

    questions[niveau].push(newQuestion);
    await writeQuestions(questions);
    res.status(201).json(newQuestion);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// 🔹 Modifier une question
router.put('/:niveau/:id', async (req, res) => {
  try {
    const { niveau, id } = req.params;
    const { typeQuestion, question, enonceImageUrl, choices, correctIndex, typeIndice, hint, indiceImageUrl } = req.body;

    const questions = await readQuestions();
    const index = (questions[niveau] || []).findIndex(q => q.id === id);
    if (index === -1) return res.status(404).json({ error: 'Not found' });

    questions[niveau][index] = {
      id,
      typeQuestion: typeQuestion || 0,
      question: question || null,
      enonceImageUrl: enonceImageUrl || null,
      choices,
      correctIndex,
      typeIndice: typeIndice || 0,
      hint: hint || null,
      indiceImageUrl: indiceImageUrl || null
    };

    await writeQuestions(questions);
    res.json(questions[niveau][index]);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// 🔹 Supprimer une question
router.delete('/:niveau/:id', async (req, res) => {
  try {
    const { niveau, id } = req.params;
    const questions = await readQuestions();
    const index = (questions[niveau] || []).findIndex(q => q.id === id);
    if (index === -1) return res.status(404).json({ error: 'Not found' });

    const deleted = questions[niveau].splice(index, 1)[0];
    await writeQuestions(questions);
    res.json({ message: 'Deleted', question: deleted });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;