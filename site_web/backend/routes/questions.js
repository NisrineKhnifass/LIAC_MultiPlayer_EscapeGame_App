const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

const DATA_FILE = '/data/questions.json';
const INIT_FILE = path.join(__dirname, '../data/questions.json');

// Copier données initiales si volume vide
async function initData() {
  try {
    await fs.access(DATA_FILE);
  } catch {
    const data = await fs.readFile(INIT_FILE, 'utf8');
    await fs.writeFile(DATA_FILE, data);
  }
}

async function readQuestions() {
  await initData();
  const data = await fs.readFile(DATA_FILE, 'utf8');
  return JSON.parse(data);
}

async function writeQuestions(questions) {
  await fs.writeFile(DATA_FILE, JSON.stringify(questions, null, 2), 'utf8');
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
    const { question, choices, correctIndex, hint } = req.body;
    if (!question || !choices || correctIndex === undefined) {
      return res.status(400).json({ error: 'Invalid data' });
    }
    
    const questions = await readQuestions();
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
    await writeQuestions(questions);
    res.status(201).json(newQuestion);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

router.put('/:id', async (req, res) => {
  try {
    const { question, choices, correctIndex, hint } = req.body;
    const questions = await readQuestions();
    const index = questions.findIndex(q => q.id === req.params.id);
    if (index === -1) return res.status(404).json({ error: 'Not found' });
    
    questions[index] = { id: req.params.id, question, choices, correctIndex, hint: hint || '' };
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