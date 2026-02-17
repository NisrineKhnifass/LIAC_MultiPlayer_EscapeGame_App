const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

// ⬇️ Chemin relatif au projet (pour développement local)
const DATA_FILE = path.join(__dirname, '../data/questions.json');

async function readQuestions() {
  try {
    const data = await fs.readFile(DATA_FILE, 'utf8');
    return JSON.parse(data);
  } catch (error) {
    console.log('⚠️ Fichier questions.json non trouvé, création...');
    // Créer le fichier avec un tableau vide
    await fs.mkdir(path.dirname(DATA_FILE), { recursive: true });
    await fs.writeFile(DATA_FILE, '[]', 'utf8');
    return [];
  }
}

async function writeQuestions(questions) {
  await fs.writeFile(DATA_FILE, JSON.stringify(questions, null, 2), 'utf8');
  console.log('✅ Questions sauvegardées dans:', DATA_FILE);
}

router.get('/', async (req, res) => {
  try {
    const questions = await readQuestions();
    res.json(questions);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

router.get('/:id', async (req, res) => {
  try {
    const questions = await readQuestions();
    const question = questions.find(q => q.id === req.params.id);
    if (!question) return res.status(404).json({ error: 'Not found' });
    res.json(question);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

router.post('/', async (req, res) => {
  try {
    const { 
      typeQuestion,
      question,
      enonceImageUrl,
      choices, 
      correctIndex, 
      typeIndice,
      hint,
      indiceImageUrl
    } = req.body;
    
    console.log('📥 Requête POST reçue:', req.body);
    
    // Validation basique
    if (!choices || correctIndex === undefined) {
      console.log('❌ Validation échouée');
      return res.status(400).json({ error: 'Invalid data: choices and correctIndex required' });
    }
    
    const questions = await readQuestions();
    const maxId = questions.reduce((max, q) => {
      const num = parseInt(q.id.replace('Q', ''));
      return num > max ? num : max;
    }, 0);
    
    const newQuestion = {
      id: `Q${maxId + 1}`,
      typeQuestion: typeQuestion !== undefined ? typeQuestion : 0,
      question: question || null,
      enonceImageUrl: enonceImageUrl || null,
      choices,
      correctIndex,
      typeIndice: typeIndice !== undefined ? typeIndice : 0,
      hint: hint || null,
      indiceImageUrl: indiceImageUrl || null
    };
    
    console.log('✅ Nouvelle question:', newQuestion.id);
    
    questions.push(newQuestion);
    await writeQuestions(questions);
    res.status(201).json(newQuestion);
  } catch (error) {
    console.error('❌ Erreur POST:', error);
    res.status(500).json({ error: error.message });
  }
});

router.put('/:id', async (req, res) => {
  try {
    const { 
      typeQuestion,
      question, 
      enonceImageUrl,
      choices, 
      correctIndex, 
      typeIndice,
      hint,
      indiceImageUrl
    } = req.body;
    
    const questions = await readQuestions();
    const index = questions.findIndex(q => q.id === req.params.id);
    if (index === -1) return res.status(404).json({ error: 'Not found' });
    
    questions[index] = { 
      id: req.params.id, 
      typeQuestion: typeQuestion !== undefined ? typeQuestion : 0,
      question: question || null,
      enonceImageUrl: enonceImageUrl || null,
      choices, 
      correctIndex, 
      typeIndice: typeIndice !== undefined ? typeIndice : 0,
      hint: hint || null,
      indiceImageUrl: indiceImageUrl || null
    };
    
    await writeQuestions(questions);
    res.json(questions[index]);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

router.delete('/:id', async (req, res) => {
  try {
    const questions = await readQuestions();
    const index = questions.findIndex(q => q.id === req.params.id);
    if (index === -1) return res.status(404).json({ error: 'Not found' });
    
    const deleted = questions.splice(index, 1)[0];
    await writeQuestions(questions);
    res.json({ message: 'Deleted', question: deleted });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;