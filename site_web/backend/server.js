const express = require('express');
const cors = require('cors');
//const https = require('https');
//const fs = require('fs');
const questionsRouter = require('./routes/questions');
const teamsRouter = require('./routes/teams');
const configRouter = require('./routes/config');
const gameRouter = require('./routes/game');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors({ origin: '*' }));
app.use(express.json());
app.use('/questions', questionsRouter);
app.use('/teams', teamsRouter);
app.use('/config', configRouter);   
app.use('/game', gameRouter);

app.get('/', (req, res) => {
  res.json({ message: 'Escape Game API - Running' });
});

/**const options = {
  key: fs.readFileSync('server.key'),
  cert: fs.readFileSync('server.cert')
};*/

app.listen(PORT,'0.0.0.0', () => {
  console.log(`HTTPS server running on port ${PORT}`);
});