const express = require('express');
const path = require('path');
const cors = require('cors');
const app = express();
const PORT = 3000;

app.use(cors()); // important pour Flutter Web

app.get('/questions', (req, res) => {
  res.sendFile(path.join(__dirname, 'assets', 'Question.json')); // ou Question.json
});

app.listen(PORT, () => {
  console.log(`Server running at http://localhost:${PORT}`);
});
