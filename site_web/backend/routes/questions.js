const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

const DATA_FILE = path.join(__dirname, '../data/questions.json');

// Helper: Lire les questions
async function readQuestions() {
  try {
    const data = await fs.readFile(DATA_FILE, 'utf8');
    return JSON.parse(data);
  } catch (error) {
    console.error('Erreur lecture:', error);
    return [];
  }
}

// Helper: Écrire les questions
async function writeQuestions(questions) {
  try {
    await fs.writeFile(DATA_FILE, JSON.stringify(questions, null, 2), 'utf8');
    return true;
  } catch (error) {
    console.error('Erreur écriture:', error);
    return false;
  }
}

// GET /questions - Récupérer toutes les questions
router.get('/', async (req, res) => {
  try {
    const questions = await readQuestions();
    res.json(questions);
  } catch (error) {
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// GET /questions/:id - Récupérer une question par ID
router.get('/:id', async (req, res) => {
  try {
    const questions = await readQuestions();
    const question = questions.find(q => q.id === req.params.id);
    
    if (!question) {
      return res.status(404).json({ error: 'Question non trouvée' });
    }
    
    res.json(question);
  } catch (error) {
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// POST /questions - Créer une nouvelle question
router.post('/', async (req, res) => {
  try {
    const { question, choices, correctIndex, hint } = req.body;
    
    // Validation
    if (!question || !choices || !Array.isArray(choices) || correctIndex === undefined) {
      return res.status(400).json({ error: 'Données invalides' });
    }
    
    const questions = await readQuestions();
    
    // Générer ID automatique
    const maxId = questions.reduce((max, q) => {
      const num = parseInt(q.id.replace('Q', ''));
      return num > max ? num : max;
    }, 0);
    
    const newQuestion = {
      id: `Q${maxId + 1}`,
      question,
      choices,
      correctIndex,
      hint: hint || ''
    };
    
    questions.push(newQuestion);
    
    const success = await writeQuestions(questions);
    
    if (success) {
      res.status(201).json(newQuestion);
    } else {
      res.status(500).json({ error: 'Erreur sauvegarde' });
    }
  } catch (error) {
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// PUT /questions/:id - Modifier une question
router.put('/:id', async (req, res) => {
  try {
    const { question, choices, correctIndex, hint } = req.body;
    const questions = await readQuestions();
    const index = questions.findIndex(q => q.id === req.params.id);
    
    if (index === -1) {
      return res.status(404).json({ error: 'Question non trouvée' });
    }
    
    questions[index] = {
      id: req.params.id,
      question,
      choices,
      correctIndex,
      hint: hint || ''
    };
    
    const success = await writeQuestions(questions);
    
    if (success) {
      res.json(questions[index]);
    } else {
      res.status(500).json({ error: 'Erreur sauvegarde' });
    }
  } catch (error) {
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// DELETE /questions/:id - Supprimer une question
router.delete('/:id', async (req, res) => {
  try {
    const questions = await readQuestions();
    const index = questions.findIndex(q => q.id === req.params.id);
    
    if (index === -1) {
      return res.status(404).json({ error: 'Question non trouvée' });
    }
    
    const deleted = questions.splice(index, 1)[0];
    const success = await writeQuestions(questions);
    
    if (success) {
      res.json({ message: 'Question supprimée', question: deleted });
    } else {
      res.status(500).json({ error: 'Erreur sauvegarde' });
    }
  } catch (error) {
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

module.exports = router;