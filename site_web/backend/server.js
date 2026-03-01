const express = require('express');
const cors = require('cors');
const questionsRouter = require('./routes/questions');
const teamsRouter = require('./routes/teams');
const configRouter = require('./routes/config');
const gameRouter = require('./routes/game');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors({ origin: '*' }));
app.use(express.json());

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

app.listen(PORT, '0.0.0.0', () => console.log(`Server running on port ${PORT}`));