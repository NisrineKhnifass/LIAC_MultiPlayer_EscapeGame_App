const express = require('express');
const cors = require('cors');
const https = require('https');
const fs = require('fs');
const questionsRouter = require('./routes/questions');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors({ origin: '*' }));
app.use(express.json());
app.use('/questions', questionsRouter);

app.get('/', (req, res) => {
  res.json({ message: 'Escape Game API - Running' });
});

const options = {
  key: fs.readFileSync('server.key'),
  cert: fs.readFileSync('server.cert')
};

https.createServer(options, app).listen(PORT, () => {
  console.log(`HTTPS server running on port ${PORT}`);
});