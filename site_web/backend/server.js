const express = require('express');
const cors = require('cors');
const questionsRouter = require('./routes/questions');
const teamsRouter = require('./routes/teams');
const configRouter = require('./routes/config');
const gameRouter = require('./routes/game');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;
const HOST = process.env.NODE_ENV === 'production' ? '0.0.0.0' : 'localhost';

app.use(cors({ origin: '*' }));
app.use(express.json());

const dataDir = path.join(__dirname, 'data');
if (!fs.existsSync(dataDir)) {
  fs.mkdirSync(dataDir, { recursive: true });
}

const defaultConfig = {
  totalZones: 3,
  maxTeams: 2,
  zoneTimeout: 1800000,
  zones: [0, 0, 0]
};
const configPath = path.join(dataDir, 'config.json');
if (!fs.existsSync(configPath)) {
  fs.writeFileSync(configPath, JSON.stringify(defaultConfig, null, 2));
}

const defaultTeams = [];
const teamsPath = path.join(dataDir, 'teams.json');
if (!fs.existsSync(teamsPath)) {
  fs.writeFileSync(teamsPath, JSON.stringify(defaultTeams, null, 2));
}

const defaultQuestions = { niveau1: [], niveau2: [] };
const questionsPath = path.join(dataDir, 'questions.json');
if (!fs.existsSync(questionsPath)) {
  fs.writeFileSync(questionsPath, JSON.stringify(defaultQuestions, null, 2));
}

let niveauDuJour = 1;

app.get('/niveau-du-jour', (req, res) => res.json({ niveau: niveauDuJour }));

app.post('/niveau-du-jour', (req, res) => {
  const { niveau } = req.body;
  if (niveau === 1 || niveau === 2) {
    niveauDuJour = niveau;
    res.json({ success: true, niveau: niveauDuJour });
  } else {
    res.status(400).json({ error: 'Niveau invalide' });
  }
});

app.use('/questions', questionsRouter);
app.use('/teams', teamsRouter);
app.use('/config', configRouter);
app.use('/game', gameRouter);

app.get('/', (req, res) => res.json({ message: 'Escape Game API - Running' }));

app.listen(PORT, HOST, () => {
  console.log(` Server running on http://${HOST}:${PORT}`);
});