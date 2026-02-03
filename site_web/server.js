// const express = require('express');
// const path = require('path');
// const cors = require('cors');
// const app = express();
// const PORT = 3000;

// app.use(cors()); // important pour Flutter Web

// app.get('/questions', (req, res) => {
//   res.sendFile(path.join(__dirname, 'assets', 'Question.json')); // ou Question.json
// });

// app.listen(PORT, () => {
//   console.log(`Server running at http://localhost:${PORT}`);
// });


const express = require('express');
const cors = require('cors');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors()); // Permet les requêtes depuis l'app mobile
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Servir les fichiers statiques du frontend
app.use(express.static(path.join(__dirname, 'frontend')));

// Routes API
const questionsRouter = require('./backend/routes/questions');
app.use('/api/questions', questionsRouter);

// Route par défaut pour le frontend
app.get('*', (req, res) => {
  res.sendFile(path.join(__dirname, 'frontend', 'index.html'));
});

// Démarrage du serveur
app.listen(PORT, () => {
  console.log(`🚀 Serveur démarré sur http://localhost:${PORT}`);
  console.log(`📡 API disponible sur http://localhost:${PORT}/api/questions`);
});